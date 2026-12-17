using System;
using System.Linq;
using System.Reflection;
using System.Runtime.CompilerServices;
using BepInEx;
using BepInEx.Logging;
using HarmonyLib;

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
