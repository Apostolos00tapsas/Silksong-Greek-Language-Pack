using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.CompilerServices;
using BepInEx;
using BepInEx.Logging;
using HarmonyLib;
using Newtonsoft.Json;

namespace SilksongGreek.RuntimeFixes;

[BepInPlugin(PluginGuid, PluginName, PluginVersion)]
[BepInDependency("io.github.carrieforle.customtranslation", BepInDependency.DependencyFlags.HardDependency)]
public sealed class RuntimeFixesPlugin : BaseUnityPlugin
{
    public const string PluginGuid = "io.github.apostolos00tapsas.silksonggreek.runtimefixes";
    public const string PluginName = "Silksong Greek Runtime Fixes";
    public const string PluginVersion = "1.1.15";

    private static ManualLogSource? log;
    private static string? lastAppliedLanguage;
    private static bool menuLanguagePipelineReady;
    private static int customTranslationFontBuildDepth;
    private static readonly Harmony harmony = new(PluginGuid);
    private static readonly ConditionalWeakTable<object, FontBaseline> fontBaselines = new();
    private static readonly ConditionalWeakTable<object, FontDiagnosticState> fontDiagnosticStates = new();
    private static readonly object translationCacheLock = new();
    private static readonly Dictionary<string, CachedTranslationFile> translationJsonCache = new(StringComparer.OrdinalIgnoreCase);

    private sealed class CachedTranslationFile
    {
        public CachedTranslationFile(long lastWriteTicks, Dictionary<string, Dictionary<string, string>> sheets)
        {
            LastWriteTicks = lastWriteTicks;
            Sheets = sheets;
        }
        public long LastWriteTicks { get; }
        public Dictionary<string, Dictionary<string, string>> Sheets { get; }
    }

    private sealed class FontBaseline
    {
        public FontBaseline(float size) => Size = size;
        public float Size { get; }
    }

    private sealed class FontDiagnosticState
    {
        public int Calls { get; set; }
    }

    private void Awake()
    {
        log = Logger;
        PatchSavedLanguageValidation();
        PatchAppliedLanguageTracking();
        PatchCurrentLanguageIndex();
        PatchLanguageSwitch();
        PatchFontScaling();
        // The translation JSON and font-atlas optimizations are intentionally disabled.
        // Their runtime behavior must be validated independently before being re-enabled.
    }

    // The base game validates its saved language before CustomTranslation.Start()
    // can register custom languages such as EL. Present EN only to this one early
    // validation call; CustomTranslation subsequently restores the saved EL language.
    private void PatchSavedLanguageValidation()
    {
        var settingsType = AccessTools.TypeByName("LocalizationProjectSettings");
        var target = settingsType is null
            ? null
            : AccessTools.Method(settingsType, "TryGetSavedLanguageCode", new[] { typeof(string).MakeByRefType() });

        if (target is null)
        {
            Logger.LogWarning("Could not locate LocalizationProjectSettings.TryGetSavedLanguageCode; early custom-language validation workaround was not installed.");
            return;
        }

        harmony.Patch(target, postfix: new HarmonyMethod(
            typeof(RuntimeFixesPlugin).GetMethod(nameof(AllowCustomSavedLanguage), BindingFlags.NonPublic | BindingFlags.Static))
        { priority = Priority.Last });

        Logger.LogInfo("Installed early custom-language saved-setting compatibility for EL.");
    }

    private static void AllowCustomSavedLanguage(ref string languageCode, ref bool __result)
    {
        if (__result && string.Equals(languageCode, "EL", StringComparison.OrdinalIgnoreCase))
        {
            languageCode = "EN";
            log?.LogInfo("Passed EN to the game initial saved-language validation; CustomTranslation will restore the saved EL language after registering custom languages.");
        }
    }

    // Track the language only after CustomTranslation has completed its DoSwitch prefix.
    // Harmony postfixes still run when another prefix skips the original method.
    private void PatchAppliedLanguageTracking()
    {
        var languageType = AccessTools.TypeByName("TeamCherry.Localization.Language");
        var target = languageType?.GetMethods(BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Static | BindingFlags.Instance)
            .FirstOrDefault(method => method.Name == "DoSwitch" && method.GetParameters().Length == 1);

        if (target is null)
        {
            Logger.LogWarning("Could not locate Language.DoSwitch(LanguageCode); applied-language tracking was not installed.");
            return;
        }

        harmony.Patch(target, postfix: new HarmonyMethod(
            typeof(RuntimeFixesPlugin).GetMethod(nameof(RecordAppliedLanguage), BindingFlags.NonPublic | BindingFlags.Static))
        { priority = Priority.Last });

        Logger.LogInfo($"Installed applied-language tracking on {target.DeclaringType?.FullName}.{target.Name}.");
    }

    private static void RecordAppliedLanguage(object __0)
    {
        var language = __0?.ToString();
        if (string.IsNullOrWhiteSpace(language))
            return;

        lastAppliedLanguage = language;
        log?.LogInfo($"Recorded successfully applied language '{language}'.");
    }

    private void PatchLanguageSwitch()
    {
        // CustomTranslation patches this method and performs three operations:
        // SwitchLanguage, GameManager.RefreshLocalization and UpdateText.
        // Guarding SwitchLanguage alone still allows the latter two operations to
        // run and can repeatedly apply CustomTranslation's multiplicative font scale.
        var menuType = AccessTools.TypeByName("UnityEngine.UI.MenuLanguageSetting");
        var target = menuType is null ? null : AccessTools.Method(menuType, "UpdateLanguageSetting", Type.EmptyTypes);

        if (target is null)
        {
            Logger.LogError("Could not locate MenuLanguageSetting.UpdateLanguageSetting; same-language guard was not installed.");
            return;
        }

        harmony.Patch(target,
            prefix: new HarmonyMethod(
                typeof(RuntimeFixesPlugin).GetMethod(nameof(SkipRedundantMenuLanguageSetting), BindingFlags.NonPublic | BindingFlags.Static))
            { priority = Priority.First },
            postfix: new HarmonyMethod(
                typeof(RuntimeFixesPlugin).GetMethod(nameof(MarkMenuLanguagePipelineReady), BindingFlags.NonPublic | BindingFlags.Static))
            { priority = Priority.Last });

        Logger.LogInfo($"Installed same-language menu guard and first-menu-apply tracking on {target.DeclaringType?.FullName}.{target.Name}.");
    }


    // Reinforce CustomTranslation's custom-language index mapping at the explicit
    // refresh point. The mapping is identical and idempotent; it does not interfere
    // with native-language selections or subsequent language changes.
    private void PatchCurrentLanguageIndex()
    {
        var menuType = AccessTools.TypeByName("UnityEngine.UI.MenuLanguageSetting");
        var target = menuType is null ? null : AccessTools.Method(menuType, "RefreshCurrentIndex", Type.EmptyTypes);

        if (target is null)
        {
            Logger.LogWarning("Could not locate MenuLanguageSetting.RefreshCurrentIndex; custom-language menu index synchronization was not installed.");
            return;
        }

        harmony.Patch(target, postfix: new HarmonyMethod(
            typeof(RuntimeFixesPlugin).GetMethod(nameof(SynchronizeCurrentLanguageIndex), BindingFlags.NonPublic | BindingFlags.Static))
        { priority = Priority.First });

        Logger.LogInfo($"Installed custom-language index synchronization on {target.DeclaringType?.FullName}.{target.Name}.");
    }

    private static void SynchronizeCurrentLanguageIndex(object __instance)
    {
        try
        {
            var languageType = AccessTools.TypeByName("TeamCherry.Localization.Language");
            var pluginType = AccessTools.TypeByName("CustomTranslation.CustomTranslationPlugin");
            var languageReader = pluginType is null ? null : ReadMember(pluginType, "languageReader", isStatic: true);
            var customLanguages = languageReader is null ? null : ReadMember(languageReader, "LanguageList") as IEnumerable;
            var menuType = AccessTools.TypeByName("UnityEngine.UI.MenuLanguageSetting");
            var nativeLanguages = menuType is null ? null : ReadMember(menuType, "langs", isStatic: true) as IEnumerable;
            var activeLanguage = languageType is null
                ? lastAppliedLanguage
                : ReadMember(languageType, "_currentLanguage", isStatic: true)?.ToString() ?? lastAppliedLanguage;

            if (string.IsNullOrWhiteSpace(activeLanguage) || customLanguages is null || nativeLanguages is null)
                return;

            var nativeList = nativeLanguages.Cast<object?>().ToList();
            var customList = customLanguages.Cast<object?>().ToList();
            var customIndex = customList.FindIndex(language =>
                string.Equals(language?.ToString(), activeLanguage, StringComparison.OrdinalIgnoreCase));
            if (customIndex < 0)
                return;

            var targetIndex = nativeList.Count + customIndex;
            var previousValue = ReadMember(__instance, "selectedOptionIndex");
            var previousIndex = previousValue is null ? -1 : Convert.ToInt32(previousValue);
            if (previousIndex == targetIndex)
                return;

            WriteMember(__instance, "selectedOptionIndex", targetIndex);
            log?.LogInfo(
                $"Synchronized custom-language menu index: language='{activeLanguage}'; " +
                $"previousIndex={previousIndex}; selectedOptionIndex={targetIndex}.");
        }
        catch (Exception ex)
        {
            var cause = UnwrapException(ex);
            log?.LogWarning($"Custom-language menu index synchronization failed open: {cause.GetType().Name}: {cause.Message}");
        }
    }

    // The startup DoSwitch restores EL before the game has fully applied the custom
    // language to all UI/font objects. Permit the first menu selection to run through
    // CustomTranslation even when it selects the already-active language. After that
    // full menu-driven refresh, redundant same-language selections can safely be skipped.
    private static void MarkMenuLanguagePipelineReady()
    {
        if (menuLanguagePipelineReady)
            return;

        menuLanguagePipelineReady = true;
        log?.LogInfo("Completed the first menu-driven language application; same-language guard is now active.");
    }

    // Mirror CustomTranslation's own index mapping exactly: native options come from
    // MenuLanguageSetting.langs, followed by custom options from languageReader.LanguageList.
    // optionList is a display list and is not the source used by its switch handler.
    private static bool SkipRedundantMenuLanguageSetting(object __instance)
    {
        try
        {
            var entryIndex = ReadMember(__instance, "selectedOptionIndex");
            log?.LogInfo(
                $"Same-language guard entered: selectedOptionIndex={(entryIndex is null ? "<null>" : entryIndex)}; " +
                $"lastAppliedLanguage={(lastAppliedLanguage ?? "<null>")}.");

            var menuType = AccessTools.TypeByName("UnityEngine.UI.MenuLanguageSetting");
            var pluginType = AccessTools.TypeByName("CustomTranslation.CustomTranslationPlugin");
            var languageReader = pluginType is null ? null : ReadMember(pluginType, "languageReader", isStatic: true);

            var selectedIndexValue = ReadMember(__instance, "selectedOptionIndex");
            var nativeLanguages = menuType is null ? null : ReadMember(menuType, "langs", isStatic: true) as IEnumerable;
            var customLanguages = languageReader is null ? null : ReadMember(languageReader, "LanguageList") as IEnumerable;
            var appliedLanguage = lastAppliedLanguage;

            if (selectedIndexValue is null || nativeLanguages is null || customLanguages is null || string.IsNullOrWhiteSpace(appliedLanguage))
            {
                log?.LogWarning(
                    $"Same-language guard diagnostic: could not read required menu state. " +
                    $"selectedOptionIndex={(selectedIndexValue is null ? "<null>" : selectedIndexValue)}; " +
                    $"nativeLanguages={(nativeLanguages is null ? "<null>" : nativeLanguages.GetType().FullName)}; " +
                    $"customLanguages={(customLanguages is null ? "<null>" : customLanguages.GetType().FullName)}; " +
                    $"lastAppliedLanguage={(appliedLanguage ?? "<null>")}.");
                return true;
            }

            var nativeList = nativeLanguages.Cast<object?>().ToList();
            var customList = customLanguages.Cast<object?>().ToList();
            var selectedIndex = Convert.ToInt32(selectedIndexValue);

            string? requestedLanguage;
            if (selectedIndex >= 0 && selectedIndex < nativeList.Count)
            {
                requestedLanguage = nativeList[selectedIndex]?.ToString();
            }
            else
            {
                var customIndex = selectedIndex - nativeList.Count;
                if (customIndex < 0 || customIndex >= customList.Count)
                {
                    log?.LogWarning(
                        $"Same-language guard diagnostic: selected index is outside the language lists. " +
                        $"selectedOptionIndex={selectedIndex}; nativeLanguageCount={nativeList.Count}; " +
                        $"customLanguageCount={customList.Count}; lastAppliedLanguage={appliedLanguage}.");
                    return true;
                }

                requestedLanguage = customList[customIndex]?.ToString();
            }

            log?.LogInfo(
                $"Same-language guard resolved selection: selectedOptionIndex={selectedIndex}; " +
                $"nativeLanguageCount={nativeList.Count}; customLanguageCount={customList.Count}; " +
                $"requestedLanguage='{requestedLanguage ?? "<null>"}'; lastAppliedLanguage='{appliedLanguage}'.");

            if (string.IsNullOrEmpty(requestedLanguage))
            {
                log?.LogWarning(
                    $"Same-language guard diagnostic: selected language is empty. " +
                    $"selectedOptionIndex={selectedIndex}; nativeLanguageCount={nativeList.Count}; " +
                    $"customLanguageCount={customList.Count}; lastAppliedLanguage={appliedLanguage}.");
                return true;
            }

            if (!menuLanguagePipelineReady)
            {
                log?.LogInfo(
                    $"Allowed first menu-driven language application '{requestedLanguage}' while active language is '{appliedLanguage}'; " +
                    "startup restoration is not treated as a fully initialized UI/font refresh.");
                return true;
            }

            if (!string.Equals(requestedLanguage, appliedLanguage, StringComparison.OrdinalIgnoreCase))
            {
                log?.LogInfo(
                    $"Different-language menu selection: selectedOptionIndex={selectedIndex}; " +
                    $"requestedLanguage='{requestedLanguage}'; lastAppliedLanguage='{appliedLanguage}'.");
                return true;
            }

            log?.LogInfo(
                $"Skipped redundant MenuLanguageSetting.UpdateLanguageSetting('{requestedLanguage}'); " +
                "no language reload, font rescale or menu refresh required.");
            return false;
        }
        catch (Exception ex)
        {
            var cause = UnwrapException(ex);
            log?.LogWarning($"Same-language menu guard failed open: {cause.GetType().Name}: {cause.Message}");
            return true;
        }
    }

    private void PatchTranslationJsonCache()
    {
        var translationType = AccessTools.TypeByName("CustomTranslation.Translation");
        var target = translationType is null ? null : AccessTools.Method(translationType, "UpdateSheet", Type.EmptyTypes);
        if (target is null)
        {
            Logger.LogWarning("Could not locate CustomTranslation.Translation.UpdateSheet; JSON cache was not installed.");
            return;
        }

        harmony.Patch(target, prefix: new HarmonyMethod(
            typeof(RuntimeFixesPlugin).GetMethod(nameof(UseCachedTranslationJson), BindingFlags.NonPublic | BindingFlags.Static))
        { priority = Priority.First });

        Logger.LogInfo("Installed cached entry.json deserialization for CustomTranslation.");
    }

    private static bool UseCachedTranslationJson(object __instance, ref bool __result)
    {
        try
        {
            var entry = ReadMember(__instance, "entry");
            if (entry is null || !string.Equals(ReadMember(entry, "kind")?.ToString(), "Single", StringComparison.OrdinalIgnoreCase))
                return true;

            var location = ReadMember(entry, "location");
            var directory = ReadMember(location!, "FullName")?.ToString();
            if (string.IsNullOrWhiteSpace(directory))
                return true;

            var path = Path.Combine(directory, "entry.json");
            if (!File.Exists(path))
                return true;

            var lastWriteTicks = File.GetLastWriteTimeUtc(path).Ticks;
            CachedTranslationFile cached;
            lock (translationCacheLock)
            {
                if (!translationJsonCache.TryGetValue(path, out cached!) || cached.LastWriteTicks != lastWriteTicks)
                {
                    var parsed = JsonConvert.DeserializeObject<Dictionary<string, Dictionary<string, string>>>(File.ReadAllText(path));
                    if (parsed is null)
                        return true;

                    cached = new CachedTranslationFile(lastWriteTicks, parsed);
                    translationJsonCache[path] = cached;
                    log?.LogInfo($"Parsed and cached translation file '{Path.GetFileName(path)}'.");
                }
            }

            var languageType = AccessTools.TypeByName("TeamCherry.Localization.Language");
            var settings = languageType is null ? null : ReadMember(languageType, "Settings", isStatic: true);
            var sheetTitles = settings is null ? null : ReadMember(settings, "sheetTitles") as IEnumerable;
            var currentSheets = languageType is null ? null : ReadMember(languageType, "_currentEntrySheets", isStatic: true) as IDictionary;
            if (sheetTitles is null || currentSheets is null)
                return true;

            foreach (var sheetValue in sheetTitles)
            {
                var sheet = sheetValue?.ToString();
                if (string.IsNullOrEmpty(sheet) || !cached.Sheets.TryGetValue(sheet, out var translatedEntries))
                    continue;

                if (currentSheets[sheet] is not IDictionary sheetDictionary)
                {
                    sheetDictionary = new Dictionary<string, string>();
                    currentSheets[sheet] = sheetDictionary;
                }

                foreach (var pair in translatedEntries)
                    sheetDictionary[pair.Key] = pair.Value;
            }

            __result = true;
            return false;
        }
        catch (Exception ex)
        {
            log?.LogWarning($"Translation JSON cache failed open: {ex.GetType().Name}: {ex.Message}");
            return true;
        }
    }

    // CustomTranslation 0.2.0 uses FontAssetBuilder.Create() with CharList=null.
    // CustomFont 0.1.1 then asks TMP to add the entire 16-bit Unicode range even
    // though the Greek translation only needs a small, known set of characters.
    // Scope the optimization to CustomTranslation.Text.CreateFontFrom so the
    // separate CustomFont plugin's own font builder is left untouched.
    private void PatchCustomTranslationFontAtlas()
    {
        var textType = AccessTools.TypeByName("CustomTranslation.Text");
        var createFont = textType is null
            ? null
            : AccessTools.Method(textType, "CreateFontFrom", new[] { typeof(FileInfo) });
        var builderType = AccessTools.TypeByName("CustomFont.FontAssetBuilder");
        var createAtlas = builderType is null
            ? null
            : AccessTools.Method(builderType, "Create", Type.EmptyTypes);

        if (createFont is null || createAtlas is null)
        {
            Logger.LogWarning(
                "Could not locate CustomTranslation.Text.CreateFontFrom or CustomFont.FontAssetBuilder.Create; " +
                "translation font atlas character limiting was not installed.");
            return;
        }

        harmony.Patch(createFont,
            prefix: new HarmonyMethod(typeof(RuntimeFixesPlugin).GetMethod(
                nameof(BeginCustomTranslationFontBuild), BindingFlags.NonPublic | BindingFlags.Static)),
            finalizer: new HarmonyMethod(typeof(RuntimeFixesPlugin).GetMethod(
                nameof(EndCustomTranslationFontBuild), BindingFlags.NonPublic | BindingFlags.Static)));

        harmony.Patch(createAtlas, prefix: new HarmonyMethod(typeof(RuntimeFixesPlugin).GetMethod(
            nameof(LimitCustomTranslationFontAtlas), BindingFlags.NonPublic | BindingFlags.Static)));

        Logger.LogInfo("Installed translation-font atlas optimization using characters present in the active translation.");
    }

    private static void BeginCustomTranslationFontBuild()
    {
        customTranslationFontBuildDepth++;
    }

    private static Exception? EndCustomTranslationFontBuild(Exception? __exception)
    {
        if (customTranslationFontBuildDepth > 0)
            customTranslationFontBuildDepth--;

        return __exception;
    }

    private static void LimitCustomTranslationFontAtlas(object __instance)
    {
        if (customTranslationFontBuildDepth <= 0)
            return;

        try
        {
            if (ReadMember(__instance, "CharList") is not null)
                return;

            var languageType = AccessTools.TypeByName("TeamCherry.Localization.Language");
            var currentLanguage = languageType is null
                ? null
                : ReadMember(languageType, "_currentLanguage", isStatic: true);
            var pluginType = AccessTools.TypeByName("CustomTranslation.CustomTranslationPlugin");
            var reader = pluginType is null
                ? null
                : ReadMember(pluginType, "languageReader", isStatic: true);

            if (currentLanguage is null || reader is null)
                return;

            var tryGetValue = reader.GetType().GetMethods(BindingFlags.Public | BindingFlags.Instance)
                .FirstOrDefault(method => method.Name == "TryGetValue" && method.GetParameters().Length == 2);
            if (tryGetValue is null)
                return;

            var arguments = new object?[] { currentLanguage, null };
            if (tryGetValue.Invoke(reader, arguments) is not bool found || !found || arguments[1] is null)
                return;

            var entry = ReadMember(arguments[1]!, "entry");
            var location = entry is null ? null : ReadMember(entry, "location");
            var directory = location is null ? null : ReadMember(location, "FullName")?.ToString();
            if (string.IsNullOrWhiteSpace(directory))
                return;

            var path = Path.Combine(directory, "entry.json");
            if (!File.Exists(path))
                return;

            var lastWriteTicks = File.GetLastWriteTimeUtc(path).Ticks;
            CachedTranslationFile cached;
            lock (translationCacheLock)
            {
                if (!translationJsonCache.TryGetValue(path, out cached!) || cached.LastWriteTicks != lastWriteTicks)
                {
                    var parsed = JsonConvert.DeserializeObject<Dictionary<string, Dictionary<string, string>>>(
                        File.ReadAllText(path));
                    if (parsed is null)
                        return;

                    cached = new CachedTranslationFile(lastWriteTicks, parsed);
                    translationJsonCache[path] = cached;
                }
            }

            var characters = new HashSet<char>();
            for (var c = 32; c <= 126; c++)
                characters.Add((char)c);
            for (var c = 160; c <= 255; c++)
                characters.Add((char)c);

            foreach (var sheet in cached.Sheets.Values)
            {
                foreach (var value in sheet.Values)
                {
                    foreach (var character in value)
                    {
                        if (!char.IsSurrogate(character) && !char.IsControl(character))
                            characters.Add(character);
                    }
                }
            }

            var property = __instance.GetType().GetProperty(
                "CharList", BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance);
            if (property?.CanWrite != true || !property.PropertyType.IsAssignableFrom(characters.GetType()))
                return;

            property.SetValue(__instance, characters);
            log?.LogInfo(
                $"Limited CustomTranslation font atlas for '{currentLanguage}' to {characters.Count} distinct characters " +
                $"from entry.json instead of the full Unicode range.");
        }
        catch (Exception ex)
        {
            var cause = UnwrapException(ex);
            log?.LogWarning(
                $"Translation-font atlas optimization failed open: {cause.GetType().Name}: {cause.Message}");
        }
    }

    private void PatchFontScaling()
    {
        var fontType = AccessTools.TypeByName("TeamCherry.Localization.ChangeFontByLanguage")
            ?? AccessTools.AllTypes().FirstOrDefault(t => t.Name == "ChangeFontByLanguage");
        var target = fontType is null ? null : AccessTools.Method(fontType, "SetFont", Type.EmptyTypes);

        if (target is null)
        {
            Logger.LogWarning("Could not locate ChangeFontByLanguage.SetFont; non-cumulative font scaling correction was not installed.");
            return;
        }

        harmony.Patch(target,
            prefix: new HarmonyMethod(typeof(RuntimeFixesPlugin).GetMethod(nameof(CaptureFontBaseline), BindingFlags.NonPublic | BindingFlags.Static))
            { priority = Priority.First },
            postfix: new HarmonyMethod(typeof(RuntimeFixesPlugin).GetMethod(nameof(ApplyFontScaleFromBaseline), BindingFlags.NonPublic | BindingFlags.Static))
            { priority = Priority.Last });

        Logger.LogInfo($"Installed non-cumulative font scaling correction on {target.DeclaringType?.FullName}.{target.Name}.");
    }

    private static void CaptureFontBaseline(object __instance)
    {
        try
        {
            var tmpro = ReadMember(__instance, "tmpro");
            if (tmpro is null || fontBaselines.TryGetValue(tmpro, out _))
                return;

            var size = ReadMember(tmpro, "fontSize");
            if (size is not null)
                fontBaselines.Add(tmpro, new FontBaseline(Convert.ToSingle(size)));
        }
        catch (Exception ex)
        {
            log?.LogDebug($"Could not capture font baseline: {ex.Message}");
        }
    }

    private static void ApplyFontScaleFromBaseline(object __instance)
    {
        try
        {
            var tmpro = ReadMember(__instance, "tmpro");
            if (tmpro is null)
                return;

            // CustomFont records the true pre-scaling size in oldTMPros during its postfix.
            // Our postfix runs last, so prefer that canonical value over the first observed size.
            FontBaseline baseline;
            if (TryGetCustomFontBaseline(tmpro, out var customBaseline))
                baseline = new FontBaseline(customBaseline);
            else if (!fontBaselines.TryGetValue(tmpro, out baseline))
                return;

            var defaultFont = ReadMember(__instance, "defaultFont");
            var fontName = defaultFont is null ? null : ReadMember(defaultFont, "name")?.ToString();
            var translationScale = GetTranslationFontScale(fontName);
            var customFontScale = GetCustomFontScale();
            var currentSizeValue = ReadMember(tmpro, "fontSize");
            var currentSize = currentSizeValue is null ? float.NaN : Convert.ToSingle(currentSizeValue);
            var targetSize = baseline.Size * customFontScale * translationScale;

            // Keep diagnostics focused on the two fonts whose size CustomTranslation scales.
            if (fontName == "perpetua_tmpro" ||
                fontName == "trajan_bold_tmpro" ||
                fontName == "TrajanPro-Bold SDF")
            {
                var state = fontDiagnosticStates.GetValue(tmpro, _ => new FontDiagnosticState());
                state.Calls++;
                if (state.Calls <= 3 || float.IsNaN(currentSize) || Math.Abs(currentSize - targetSize) > 0.01f)
                {
                    var baselineSource = TryGetCustomFontBaseline(tmpro, out _) ? "CustomFont.oldTMPros" : "first-observed";
                    log?.LogInfo(
                        $"Font scaling diagnostic: call={state.Calls}; font='{fontName}'; " +
                        $"currentSize={currentSize}; baselineSource={baselineSource}; baseline={baseline.Size}; " +
                        $"customFontScale={customFontScale}; translationScale={translationScale}; targetSize={targetSize}.");
                }
            }

            WriteMember(tmpro, "fontSize", targetSize);
        }
        catch (Exception ex)
        {
            var cause = UnwrapException(ex);
            log?.LogWarning($"Non-cumulative font scaling correction failed: {cause.GetType().Name}: {cause.Message}");
        }
    }

    private static bool TryGetCustomFontBaseline(object tmpro, out float size)
    {
        size = 0f;
        var pluginType = AccessTools.TypeByName("CustomFont.CustomFontPlugin");
        var cache = pluginType is null ? null : ReadMember(pluginType, "oldTMPros", isStatic: true);
        if (cache is not IDictionary dictionary || !dictionary.Contains(tmpro))
            return false;

        var tuple = dictionary[tmpro];
        var originalSize = tuple is null ? null : ReadMember(tuple, "FontSize");
        if (originalSize is null)
            return false;

        size = Convert.ToSingle(originalSize);
        return true;
    }

    private static float GetTranslationFontScale(string? fontName)
    {
        if (string.IsNullOrEmpty(fontName))
            return 1f;

        var scaleProperty = fontName == "perpetua_tmpro"
            ? "TextFontScale"
            : (fontName == "trajan_bold_tmpro" || fontName == "TrajanPro-Bold SDF")
                ? "TitleFontScale"
                : null;
        if (scaleProperty is null)
            return 1f;

        var languageType = AccessTools.TypeByName("TeamCherry.Localization.Language");
        var currentLanguage = languageType is null ? null : ReadMember(languageType, "_currentLanguage", isStatic: true);
        var pluginType = AccessTools.TypeByName("CustomTranslation.CustomTranslationPlugin");
        var reader = pluginType is null ? null : ReadMember(pluginType, "languageReader", isStatic: true);
        if (currentLanguage is null || reader is null)
            return 1f;

        // Avoid the indexer: it throws when the active language has no translation entry (e.g. EN).
        var tryGetValue = reader.GetType().GetMethods(BindingFlags.Public | BindingFlags.Instance)
            .FirstOrDefault(method => method.Name == "TryGetValue" && method.GetParameters().Length == 2);
        if (tryGetValue is null)
            return 1f;

        var args = new object?[] { currentLanguage, null };
        if (tryGetValue.Invoke(reader, args) is not bool found || !found || args[1] is null)
            return 1f;

        var metadata = ReadMember(args[1]!, "metadata");
        var scale = metadata is null ? null : ReadMember(metadata, scaleProperty);
        return scale is null ? 1f : Convert.ToSingle(scale);
    }

    private static float GetCustomFontScale()
    {
        var pluginType = AccessTools.TypeByName("CustomFont.CustomFontPlugin");
        var config = pluginType is null ? null : ReadMember(pluginType, "configFontScale", isStatic: true);
        var value = config is null ? null : ReadMember(config, "Value");
        return value is null ? 1f : Convert.ToSingle(value);
    }

    private static object? ReadMember(object target, string name, bool isStatic = false)
    {
        var type = target as Type ?? target.GetType();
        var staticMember = isStatic || target is Type;
        var flags = BindingFlags.Public | BindingFlags.NonPublic |
            (staticMember ? BindingFlags.Static : BindingFlags.Instance);

        // Prefer properties: FullName, Settings, fontSize, name and ConfigEntry.Value
        // are exposed as properties in the game/mod APIs.
        var property = type.GetProperty(name, flags);
        if (property is not null && property.GetIndexParameters().Length == 0)
            return property.GetValue(target is Type ? null : target);

        var field = type.GetField(name, flags);
        return field?.GetValue(target is Type ? null : target);
    }

    private static void WriteMember(object target, string name, object value)
    {
        var type = target.GetType();
        const BindingFlags flags = BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance;

        var property = type.GetProperty(name, flags);
        if (property?.CanWrite == true)
        {
            property.SetValue(target, Convert.ChangeType(value, property.PropertyType));
            return;
        }

        var field = type.GetField(name, flags);
        if (field is not null)
            field.SetValue(target, Convert.ChangeType(value, field.FieldType));
    }

    private static Exception UnwrapException(Exception exception)
    {
        while (exception is TargetInvocationException invocation && invocation.InnerException is not null)
            exception = invocation.InnerException;
        return exception;
    }
}
