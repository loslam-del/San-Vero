using System;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;

namespace SanVero.Editor
{
    /// <summary>
    /// Reproducible Android arm64 APK build entry point for CI.
    /// </summary>
    public static class BuildCommand
    {
        public static void BuildAndroid()
        {
            string[] scenes = EditorBuildSettings.scenes
                .Where(scene => scene.enabled)
                .Select(scene => scene.path)
                .ToArray();

            if (scenes.Length == 0)
                throw new BuildFailedException("No enabled scenes are configured in Editor Build Settings.");

            foreach (string scene in scenes)
            {
                if (!File.Exists(scene))
                    throw new BuildFailedException("Configured build scene does not exist: " + scene);
            }

            const string outputDirectory = "build/Android";
            const string outputPath = outputDirectory + "/SanVero.apk";
            Directory.CreateDirectory(outputDirectory);

            EditorUserBuildSettings.SwitchActiveBuildTarget(BuildTargetGroup.Android, BuildTarget.Android);
            EditorUserBuildSettings.buildAppBundle = false;

            PlayerSettings.companyName = "San Vero Studio";
            PlayerSettings.productName = "San Vero";
            PlayerSettings.applicationIdentifier = "com.sanvero.game";
            PlayerSettings.bundleVersion = "0.1.0";
            PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
            PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android, ScriptingImplementation.IL2CPP);
            PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
            PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel26;
            PlayerSettings.Android.targetSdkVersion = AndroidSdkVersions.AndroidApiLevelAuto;
            PlayerSettings.Android.forceInternetPermission = true;
            PlayerSettings.Android.useCustomKeystore = false;

            BuildPlayerOptions options = new BuildPlayerOptions
            {
                scenes = scenes,
                locationPathName = outputPath,
                target = BuildTarget.Android,
                options = BuildOptions.None
            };

            Debug.Log("San Vero Android build: " + string.Join(", ", scenes));
            BuildReport report = BuildPipeline.BuildPlayer(options);
            BuildSummary summary = report.summary;

            if (summary.result != BuildResult.Succeeded)
                throw new BuildFailedException(
                    "San Vero Android build failed: " + summary.result +
                    " | errors: " + summary.totalErrors +
                    " | warnings: " + summary.totalWarnings);

            if (!File.Exists(outputPath) || new FileInfo(outputPath).Length == 0)
                throw new BuildFailedException("Unity reported success but the APK is missing or empty.");

            Debug.Log("SAN VERO APK SUCCESS: " + outputPath +
                      " | bytes: " + new FileInfo(outputPath).Length +
                      " | scenes: " + scenes.Length);
        }
    }
}
