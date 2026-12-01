using UnityEngine;

namespace SanVero
{
    public static class SanVeroBootstrap
    {
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        private static void CreateWorld()
        {
            if (Object.FindFirstObjectByType<SanVeroWorldRoot>() != null) return;

            var root = new GameObject("San Vero — Runtime World");
            root.AddComponent<SanVeroWorldRoot>();
        }
    }

    public sealed class SanVeroWorldRoot : MonoBehaviour
    {
        private void Awake()
        {
            Application.targetFrameRate = 60;
            Screen.orientation = ScreenOrientation.LandscapeLeft;
            Screen.sleepTimeout = SleepTimeout.NeverSleep;

            ConfigureLighting();
            gameObject.AddComponent<DeviceSystem>();
            gameObject.AddComponent<EconomySystem>();
            gameObject.AddComponent<DeviceUIController>();
            gameObject.AddComponent<SkillProgression>();
            gameObject.AddComponent<WantedSystem>();
            gameObject.AddComponent<SaveSlotSystem>();
            StoryCampaignSystem campaign = gameObject.AddComponent<StoryCampaignSystem>();

            var city = new GameObject("City Slice");
            city.transform.SetParent(transform, false);
            city.AddComponent<CityWorldBuilder>().Build();
            city.AddComponent<StreetLifeSystem>().Build(city.transform);

            var player = new GameObject("Niko — Player");
            player.transform.position = new Vector3(0f, 1.1f, -24f);
            player.AddComponent<CharacterController>();
            player.AddComponent<FirstPersonController>();
            campaign.Build(city.transform);

            var cycle = gameObject.AddComponent<DayNightCycle>();
            cycle.SetTime(10.5f);
            gameObject.AddComponent<WeatherSystem>();
        }

        private static void ConfigureLighting()
        {
            RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Flat;
            RenderSettings.ambientLight = new Color(0.58f, 0.62f, 0.7f);
            RenderSettings.fog = true;
            RenderSettings.fogColor = new Color(0.62f, 0.72f, 0.78f);
            RenderSettings.fogDensity = 0.0014f;

            var sunObject = new GameObject("San Vero Sun");
            var sun = sunObject.AddComponent<Light>();
            sun.type = LightType.Directional;
            sun.intensity = 1.15f;
            sun.color = new Color(1f, 0.91f, 0.78f);
            sun.shadows = LightShadows.Soft;
            sunObject.transform.rotation = Quaternion.Euler(48f, -32f, 0f);
        }
    }
}
