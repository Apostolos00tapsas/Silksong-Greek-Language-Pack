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
    public const string PluginVersion = "1.1.0";

    private static ManualLogSource? log;
    private static readonly Harmony harmony = new(PluginGuid);
    private static readonly ConditionalWeakTable<object, FontBaseline> fontBaselines = new();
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

    private void Awake()
    {
        log = Logger;
        PatchLanguageMenu();
        PatchFontScaling();
        PatchTranslationJsonCache();
    }

    private void PatchLanguageMenu()
    {
        // MenuLanguageSetting belongs to TeamCherry.Localization in current game builds.
        // Keep a short-name fallback for game updates that move the type.
        var menuType = AccessTools.TypeByName("TeamCherry.Localization.MenuLanguageSetting")
            ?? AccessTools.AllTypes().FirstOrDefault(t => t.Name == "MenuLanguageSetting");
        var target = menuType is null ? null : AccessTools.Method(menuType, "UpdateLanguageSetting");

        if (target is null)
        {
            Logger.LogError("Could not locate MenuLanguageSetting.UpdateLanguageSetting; same-language guard was not installed.");
            return;
        }

        harmony.Patch(target, prefix: new HarmonyMethod(
            typeof(RuntimeFixesPlugin).GetMethod(nameof(SkipRedundantLanguageSwitch), BindingFlags.NonPublic | BindingFlags.Static))
        { priority = Priority.First });

        Logger.LogInfo($"Installed same-language guard on {target.DeclaringType?.FullName}.{target.Name}.");
    }

    private static bool SkipRedundantLanguageSwitch(object __instance)
    {
        try
        {
            var menuType = __instance.GetType();
            var optionListField = AccessTools.Field(menuType, "optionList");
            var indexField = AccessTools.Field(menuType, "selectedOptionIndex");
            var indexProperty = AccessTools.Property(menuType, "selectedOptionIndex");
            var languageType = AccessTools.TypeByName("TeamCherry.Localization.Language");
            var currentLanguageField = languageType is null ? null : AccessTools.Field(languageType, "_currentLanguage");

            if (optionListField?.GetValue(null) is not string[] options || currentLanguageField is null)
                return true;

            object? indexValue = indexField?.GetValue(__instance) ?? indexProperty?.GetValue(__instance);
            if (indexValue is not int index || index < 0 || index >= options.Length)
                return true;

            var currentLanguage = currentLanguageField.GetValue(null)?.ToString();
            var selectedLanguage = options[index]?.Trim();
            if (string.IsNullOrWhiteSpace(currentLanguage) || string.IsNullOrWhiteSpace(selectedLanguage))
                return true;

            if (string.Equals(selectedLanguage, currentLanguage, StringComparison.OrdinalIgnoreCase))
            {
                log?.LogInfo($"Skipped redundant language selection '{selectedLanguage}'.");
                return false;
            }

            return true;
        }
        catch (Exception ex)
        {
            log?.LogWarning($"Same-language guard failed open: {ex.GetType().Name}: {ex.Message}");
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
            if (tmpro is null || !fontBaselines.TryGetValue(tmpro, out var baseline))
                return;

            var defaultFont = ReadMember(__instance, "defaultFont");
            var fontName = ReadMember(defaultFont, "name")?.ToString();
            var translationScale = GetTranslationFontScale(fontName);
            var customFontScale = GetCustomFontScale();
            var finalSize = baseline.Size * customFontScale * translationScale;

            WriteMember(tmpro, "fontSize", finalSize);
        }
        catch (Exception ex)
        {
            log?.LogWarning($"Non-cumulative font scaling correction failed: {ex.GetType().Name}: {ex.Message}");
        }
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

        var indexer = reader.GetType().GetProperty("Item", BindingFlags.Public | BindingFlags.Instance);
        var translation = indexer?.GetValue(reader, new[] { currentLanguage });
        var metadata = translation is null ? null : ReadMember(translation, "metadata");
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
        var flags = BindingFlags.Public | BindingFlags.NonPublic | (isStatic || target is Type ? BindingFlags.Static : BindingFlags.Instance);
        var field = AccessTools.Field(type, name);
        if (field is not null && field.IsStatic == (isStatic || target is Type))
            return field.GetValue(target is Type ? null : target);

        var property = AccessTools.Property(type, name);
        return property?.GetValue(target is Type ? null : target);
    }

    private static void WriteMember(object target, string name, object value)
    {
        var type = target.GetType();
        var property = AccessTools.Property(type, name);
        if (property?.CanWrite == true)
        {
            property.SetValue(target, Convert.ChangeType(value, property.PropertyType));
            return;
        }

        var field = AccessTools.Field(type, name);
        field?.SetValue(target, Convert.ChangeType(value, field.FieldType));
    }
}
