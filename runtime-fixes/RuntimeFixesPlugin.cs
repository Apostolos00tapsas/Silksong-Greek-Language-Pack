using System;
using BepInEx;
using HarmonyLib;
using TeamCherry.Localization;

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
        new Harmony(PluginGuid).PatchAll(typeof(LanguageMenuPatch));
        Logger.LogInfo("Runtime fixes loaded: redundant same-language switches are guarded.");
    }
}

internal static class LanguageMenuPatch
{
    [HarmonyPrefix]
    [HarmonyPriority(Priority.First)]
    [HarmonyPatch(typeof(MenuLanguageSetting), nameof(MenuLanguageSetting.UpdateLanguageSetting))]
    private static bool SkipRedundantLanguageSwitch(MenuLanguageSetting __instance)
    {
        int index = __instance.selectedOptionIndex;
        string[] options = MenuLanguageSetting.optionList;

        // Leave the original CustomTranslation handler in control if the menu
        // state is incomplete or the selected option is not a LanguageCode.
        if (options is null || index < 0 || index >= options.Length)
        {
            return true;
        }

        if (!Enum.TryParse(options[index], true, out LanguageCode selectedLanguage))
        {
            return true;
        }

        // Returning false skips CustomTranslation's prefix as well as the
        // original game method. No localization refresh is needed when the
        // selected language is already active.
        return selectedLanguage != Language._currentLanguage;
    }
}
