using System;
using System.Reflection;
using BepInEx;
using HarmonyLib;

namespace SilksongGreek.RuntimeFixes;

[BepInPlugin(PluginGuid, PluginName, PluginVersion)]
[BepInDependency("io.github.carrieforle.customtranslation", BepInDependency.DependencyFlags.HardDependency)]
public sealed class RuntimeFixesPlugin : BaseUnityPlugin
{
    public const string PluginGuid = "io.github.apostolos00tapsas.silksonggreek.runtimefixes";
    public const string PluginName = "Silksong Greek Runtime Fixes";
    public const string PluginVersion = "1.0.0";

    private void Awake()
    {
        var menuType = AccessTools.TypeByName("MenuLanguageSetting");
        var target = menuType is null ? null : AccessTools.Method(menuType, "UpdateLanguageSetting");

        if (target is null)
        {
            Logger.LogWarning("Could not locate MenuLanguageSetting.UpdateLanguageSetting; language guard was not installed.");
            return;
        }

        var prefix = new HarmonyMethod(typeof(RuntimeFixesPlugin).GetMethod(
            nameof(SkipRedundantLanguageSwitch), BindingFlags.NonPublic | BindingFlags.Static))
        {
            priority = Priority.First
        };

        new Harmony(PluginGuid).Patch(target, prefix: prefix);
        Logger.LogInfo("Runtime fixes loaded: redundant same-language switches are guarded.");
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

            Type? languageCodeType = AccessTools.TypeByName("TeamCherry.Localization.LanguageCode");
            if (languageCodeType is null || !languageCodeType.IsEnum ||
                !Enum.TryParse(languageCodeType, options[index], true, out object? selectedLanguage) ||
                selectedLanguage is null)
                return true;

            return !Equals(selectedLanguage, currentLanguageField.GetValue(null));
        }
        catch
        {
            // Fail open and preserve the existing handler on unexpected states.
            return true;
        }
    }
}
