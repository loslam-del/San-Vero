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
        public bool GameStarted { get; private set; }
        private bool worldBuilt;

        private void Awake()
        {
            Application.targetFrameRate = 60;
            Screen.orientation = ScreenOrientation.LandscapeLeft;
            Screen.sleepTimeout = SleepTimeout.NeverSleep;
            Cursor.lockState = CursorLockMode.None;
            Cursor.visible = true;
            ConfigureLighting();
            gameObject.AddComponent<SanVeroGameShell>();
        }

        public void BeginGame(bool continueGame)
        {
            if (!worldBuilt) BuildWorld();
            GameStarted = true;
            FirstPersonController controller = FindFirstObjectByType<FirstPersonController>();
            if (controller != null) controller.enabled = true;
            Time.timeScale = 1f;
            Cursor.lockState = Application.isMobilePlatform ? CursorLockMode.None : CursorLockMode.Locked;
            Cursor.visible = Application.isMobilePlatform;
            if (continueGame)
            {
                SaveSlotSystem saves = GetComponent<SaveSlotSystem>();
                if (saves != null)
                {
                    int slot = saves.GetLatestSlotIndex();
                    if (slot >= 0) saves.LoadSlot(slot);
                }
            }
        }

        public void ResetNewGameState()
        {
            StoryCampaignSystem.ResetCampaignProgress();
            EconomySystem economy = GetComponent<EconomySystem>();
            if (economy != null) economy.ResetToStartingBalance();
            WantedSystem wanted = GetComponent<WantedSystem>();
            if (wanted != null) wanted.SetHeat(0f);
            PlayerVitalsSystem vitals = FindFirstObjectByType<PlayerVitalsSystem>();
            if (vitals != null)
            {
                vitals.Restore();
                vitals.SetRespawnPoint(new Vector3(0f, 1.1f, -24f), 0f);
            }
            DayNightCycle clock = GetComponent<DayNightCycle>();
            if (clock != null) clock.SetTime(10.5f);
            FirstPersonController player = FindFirstObjectByType<FirstPersonController>();
            if (player != null) player.ResetForNewGame(new Vector3(0f, 1.1f, -24f), 0f);
        }

        public void ReturnToMainMenu()
        {
            GameStarted = false;
            Time.timeScale = 0f;
            FirstPersonController controller = FindFirstObjectByType<FirstPersonController>();
            if (controller != null)
            {
                controller.ExitCurrentVehicle();
                controller.enabled = false;
            }
            Cursor.lockState = CursorLockMode.None;
            Cursor.visible = true;
        }

        private void BuildWorld()
        {
            if (worldBuilt) return;
            worldBuilt = true;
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
            city.AddComponent<TrafficSystem>().Build(city.transform);
            HealthStation.Create(city.transform, new Vector3(17f, 0f, -16f));

            var player = new GameObject("Niko — Player");
            player.transform.position = new Vector3(0f, 1.1f, -24f);
            player.AddComponent<CharacterController>();
            player.AddComponent<FirstPersonController>();
            player.AddComponent<PlayerVitalsSystem>();
            campaign.Build(city.transform);

            var cycle = gameObject.AddComponent<DayNightCycle>();
            cycle.SetTime(10.5f);
            gameObject.AddComponent<WeatherSystem>();
            gameObject.GetComponent<SanVeroGameShell>().OnWorldBuilt();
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
