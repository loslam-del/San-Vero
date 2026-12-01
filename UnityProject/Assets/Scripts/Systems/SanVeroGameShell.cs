using UnityEngine;

namespace SanVero
{
    public sealed class PlayerVitalsSystem : MonoBehaviour
    {
        public float MaximumHealth { get; private set; } = 100f;
        public float Health { get; private set; } = 100f;
        public void ApplyDamage(float amount) => Health = Mathf.Clamp(Health - Mathf.Max(0f, amount), 0f, MaximumHealth);
        public void Heal(float amount) => Health = Mathf.Clamp(Health + Mathf.Max(0f, amount), 0f, MaximumHealth);
        public void Restore() => Health = MaximumHealth;
        public void SetHealth(float value) => Health = Mathf.Clamp(value, 0f, MaximumHealth);
    }

    public sealed class SanVeroGameShell : MonoBehaviour
    {
        private enum ScreenMode { MainMenu, News, Settings, Pause, Playing }
        private ScreenMode mode = ScreenMode.MainMenu;
        private ScreenMode newsReturnMode = ScreenMode.MainMenu;
        private SanVeroWorldRoot world;
        private EconomySystem economy;
        private WantedSystem wanted;
        private SaveSlotSystem saves;
        private StoryCampaignSystem story;
        private FirstPersonController player;
        private PlayerVitalsSystem vitals;
        private DayNightCycle cityClock;
        private WeatherSystem cityWeather;
        private GUIStyle title;
        private GUIStyle subtitle;
        private GUIStyle body;
        private GUIStyle muted;
        private GUIStyle button;
        private GUIStyle bigButton;
        private Vector2 newsScroll;
        private bool showControls = true;
        private bool showMinimap = true;
        private float masterVolume = 0.85f;
        private int qualityLevel;
        private float toastUntil;
        private string toast = "";

        private void Awake()
        {
            world = GetComponent<SanVeroWorldRoot>();
            masterVolume = Mathf.Clamp01(PlayerPrefs.GetFloat("SanVero.Settings.Volume", 0.85f));
            qualityLevel = Mathf.Clamp(PlayerPrefs.GetInt("SanVero.Settings.Quality", QualitySettings.GetQualityLevel()),
                0, Mathf.Max(0, QualitySettings.names.Length - 1));
            AudioListener.volume = masterVolume;
            QualitySettings.SetQualityLevel(qualityLevel, true);
            showControls = PlayerPrefs.GetInt("SanVero.Settings.Controls", 1) == 1;
            showMinimap = PlayerPrefs.GetInt("SanVero.Settings.Minimap", 1) == 1;
        }

        public void OnWorldBuilt()
        {
            economy = FindFirstObjectByType<EconomySystem>();
            wanted = FindFirstObjectByType<WantedSystem>();
            saves = FindFirstObjectByType<SaveSlotSystem>();
            story = FindFirstObjectByType<StoryCampaignSystem>();
            player = FindFirstObjectByType<FirstPersonController>();
            vitals = FindFirstObjectByType<PlayerVitalsSystem>();
            cityClock = FindFirstObjectByType<DayNightCycle>();
            cityWeather = FindFirstObjectByType<WeatherSystem>();
        }

        private void Update()
        {
            if (world == null || !world.GameStarted) return;
            if (Input.GetKeyDown(KeyCode.Escape))
            {
                if (mode == ScreenMode.Playing)
                {
                    mode = ScreenMode.Pause;
                    Time.timeScale = 0f;
                    if (player != null) player.enabled = false;
                    Cursor.lockState = CursorLockMode.None;
                    Cursor.visible = true;
                }
                else if (mode == ScreenMode.Pause)
                {
                    mode = ScreenMode.Playing;
                    Time.timeScale = 1f;
                    if (player != null) player.enabled = true;
                    if (!Application.isMobilePlatform) { Cursor.lockState = CursorLockMode.Locked; Cursor.visible = false; }
                }
            }
            if (mode == ScreenMode.Playing && Input.GetKeyDown(KeyCode.F1))
                showControls = !showControls;
        }

        private void EnsureStyles()
        {
            if (title != null) return;
            title = new GUIStyle(GUI.skin.label) { fontSize = 42, fontStyle = FontStyle.Bold, alignment = TextAnchor.MiddleLeft, normal = { textColor = Color.white } };
            subtitle = new GUIStyle(GUI.skin.label) { fontSize = 19, fontStyle = FontStyle.Bold, normal = { textColor = new Color(0.55f, 0.9f, 0.88f) } };
            body = new GUIStyle(GUI.skin.label) { fontSize = 16, wordWrap = true, normal = { textColor = new Color(0.92f, 0.95f, 0.97f) } };
            muted = new GUIStyle(GUI.skin.label) { fontSize = 13, wordWrap = true, normal = { textColor = new Color(0.64f, 0.72f, 0.78f) } };
            button = new GUIStyle(GUI.skin.button) { fontSize = 15, fontStyle = FontStyle.Bold, fixedHeight = 42 };
            bigButton = new GUIStyle(GUI.skin.button) { fontSize = 20, fontStyle = FontStyle.Bold, fixedHeight = 58 };
        }

        private void OnGUI()
        {
            EnsureStyles();
            if (world == null) world = GetComponent<SanVeroWorldRoot>();
            if (world == null) return;
            if (!world.GameStarted)
            {
                if (mode == ScreenMode.News) DrawNews();
                else if (mode == ScreenMode.Settings) DrawSettings();
                else DrawMenu();
                return;
            }
            if (mode == ScreenMode.Playing) DrawGameplayHUD();
            else if (mode == ScreenMode.News) DrawNews();
            else if (mode == ScreenMode.Settings) DrawSettings();
            else DrawPause();
        }

        private void DrawMenu()
        {
            float w = Screen.width;
            float h = Screen.height;
            DrawBackdrop();
            GUI.color = Color.white;
            GUI.Label(new Rect(w * 0.075f, h * 0.13f, w * 0.7f, 74f), "SAN VERO", title);
            GUI.Label(new Rect(w * 0.08f, h * 0.24f, w * 0.58f, 34f), "A CITY WITH SOMETHING TO HIDE", subtitle);
            GUI.Label(new Rect(w * 0.08f, h * 0.31f, w * 0.48f, 70f),
                "Explore the coast. Meet the people. Find out what happened beneath the old city.", body);

            Rect card = new Rect(w * 0.075f, h * 0.48f, w * 0.31f, h * 0.39f);
            Panel(card, new Color(0.035f, 0.075f, 0.1f, 0.94f));
            GUI.Label(new Rect(card.x + 22f, card.y + 16f, card.width - 44f, 30f), "YOUR STORY STARTS HERE", subtitle);
            if (GUI.Button(new Rect(card.x + 22f, card.y + 60f, card.width - 44f, 56f), "NEW GAME", bigButton))
            {
                StoryCampaignSystem.ResetCampaignProgress();
                mode = ScreenMode.Playing;
                world.BeginGame(false);
            }
            bool hasSave = HasAnySave();
            GUI.enabled = hasSave;
            if (GUI.Button(new Rect(card.x + 22f, card.y + 126f, card.width - 44f, 48f), "CONTINUE", button))
            {
                mode = ScreenMode.Playing;
                world.BeginGame(true);
            }
            GUI.enabled = true;
            if (GUI.Button(new Rect(card.x + 22f, card.y + 184f, card.width - 44f, 44f), "NEWS  /  PATCH NOTES", button))
            {
                newsReturnMode = ScreenMode.MainMenu;
                mode = ScreenMode.News;
            }
            if (GUI.Button(new Rect(card.x + 22f, card.y + 236f, card.width - 44f, 40f), "SETTINGS", button))
            {
                newsReturnMode = ScreenMode.MainMenu;
                mode = ScreenMode.Settings;
            }

            Rect side = new Rect(w * 0.67f, h * 0.22f, w * 0.25f, h * 0.54f);
            Panel(side, new Color(0.035f, 0.075f, 0.1f, 0.82f));
            GUI.Label(new Rect(side.x + 20f, side.y + 18f, side.width - 40f, 28f), "LATEST UPDATE", subtitle);
            GUI.Label(new Rect(side.x + 20f, side.y + 62f, side.width - 40f, 34f), "ALPHA 2", title);
            GUI.Label(new Rect(side.x + 20f, side.y + 120f, side.width - 40f, 115f),
                "Story foundation\nThree playable hero profiles\nCity map and mission journal\nFirst underground story area", body);
            if (GUI.Button(new Rect(side.x + 20f, side.yMax - 66f, side.width - 40f, 42f), "READ PATCH NOTES", button))
            {
                newsReturnMode = ScreenMode.MainMenu;
                mode = ScreenMode.News;
            }

            GUI.Label(new Rect(w * 0.08f, h - 38f, w * 0.7f, 22f), "ALPHA 2  •  DEVELOPMENT BUILD  •  ANDROID / PC", muted);
        }

        private bool HasAnySave()
        {
            for (int i = 0; i < 3; i++)
                if (!string.IsNullOrEmpty(PlayerPrefs.GetString("SanVero.SaveSlot." + i, ""))) return true;
            return false;
        }

        private void DrawNews()
        {
            float w = Screen.width;
            float h = Screen.height;
            DrawBackdrop();
            GUI.Label(new Rect(w * 0.08f, h * 0.08f, w * 0.7f, 58f), "SAN VERO  /  NEWS", title);
            if (GUI.Button(new Rect(w * 0.8f, h * 0.08f, w * 0.12f, 44f), "BACK", button)) mode = newsReturnMode;
            Rect panel = new Rect(w * 0.08f, h * 0.2f, w * 0.84f, h * 0.68f);
            Panel(panel, new Color(0.035f, 0.075f, 0.1f, 0.96f));
            newsScroll = GUI.BeginScrollView(new Rect(panel.x + 18f, panel.y + 18f, panel.width - 36f, panel.height - 36f), newsScroll,
                new Rect(0f, 0f, panel.width - 74f, 650f));
            float y = 0f;
            DrawPatch(ref y, "ALPHA 2", "Current development milestone",
                "Added the first story chapter structure, three selectable hero profiles, Sunny dash, Niko map scan, Miku hidden-signal reveal, friendship progression and repeatable conversations with Sunny and Miku. Save slots now preserve quest progress, selected hero, friendship, health, money, wanted heat and city time. The gameplay HUD now has a mission compass, live waypoint distance, a player-heading mini-map, city clock and weather status. The city has 14 autonomous traffic cars on two road loops, while residents use improved arm-and-leg walk cycles and wider daily activity areas. Settings persist master volume, graphics quality and HUD visibility. Pause and menu states freeze the simulation and hide gameplay overlays.", "01 DEC 2026");
            DrawPatch(ref y, "ALPHA 1", "Playable city foundation",
                "Introduced the first generated San Vero district, first-person movement, enterable prototype buildings, drivable vehicles, changing weather, day/night cycle, early street residents and pets, phone and home PC prototypes, money, skills and save slots.", "FOUNDATION");
            DrawPatch(ref y, "DEVELOPMENT NOTE", "What is still being built",
                "The full city, complete metro network, autonomous trains, mine complex, finished character models, deeper NPC routines, full interiors, complete multi-chapter story and final Android release are still in development. This page reports the current project milestone, not a released store version.", "ROADMAP");
            GUI.EndScrollView();
        }

        private void DrawPatch(ref float y, string version, string heading, string details, string date)
        {
            GUI.Label(new Rect(4f, y, 500f, 30f), version + "  /  " + date, subtitle);
            GUI.Label(new Rect(4f, y + 34f, 700f, 28f), heading, body);
            GUI.Label(new Rect(4f, y + 66f, 700f, 100f), details, muted);
            y += 190f;
        }

        private void DrawSettings()
        {
            float w = Screen.width;
            float h = Screen.height;
            DrawBackdrop();
            GUI.Label(new Rect(w * 0.08f, h * 0.1f, w * 0.7f, 58f), "SETTINGS", title);
            Rect panel = new Rect(w * 0.18f, h * 0.2f, w * 0.64f, h * 0.65f);
            Panel(panel, new Color(0.035f, 0.075f, 0.1f, 0.95f));
            GUI.Label(new Rect(panel.x + 26f, panel.y + 28f, panel.width - 52f, 28f), "DISPLAY", subtitle);
            GUI.Label(new Rect(panel.x + 26f, panel.y + 76f, panel.width - 52f, 26f), "Screen orientation: Landscape", body);
            GUI.Label(new Rect(panel.x + 26f, panel.y + 112f, panel.width - 52f, 26f), "Target frame rate: 60 FPS (device-dependent)", body);
            GUI.Label(new Rect(panel.x + 26f, panel.y + 156f, panel.width - 52f, 26f), "AUDIO", subtitle);
            GUI.Label(new Rect(panel.x + 26f, panel.y + 190f, 112f, 24f), "MASTER VOLUME", body);
            float nextVolume = GUI.HorizontalSlider(new Rect(panel.x + 150f, panel.y + 198f, panel.width - 205f, 18f), masterVolume, 0f, 1f);
            if (Mathf.Abs(nextVolume - masterVolume) > 0.01f)
            {
                masterVolume = nextVolume;
                AudioListener.volume = masterVolume;
                PlayerPrefs.SetFloat("SanVero.Settings.Volume", masterVolume);
                PlayerPrefs.Save();
            }
            GUI.Label(new Rect(panel.x + panel.width - 52f, panel.y + 190f, 38f, 24f), Mathf.RoundToInt(masterVolume * 100f) + "%", muted);
            GUI.Label(new Rect(panel.x + 26f, panel.y + 224f, 112f, 24f), "GRAPHICS", subtitle);
            GUI.Label(new Rect(panel.x + 150f, panel.y + 224f, 170f, 24f), QualityLabel(), body);
            if (GUI.Button(new Rect(panel.x + panel.width - 154f, panel.y + 220f, 54f, 34f), "−", button))
                ChangeQuality(-1);
            if (GUI.Button(new Rect(panel.x + panel.width - 92f, panel.y + 220f, 66f, 34f), "+", button))
                ChangeQuality(1);
            GUI.Label(new Rect(panel.x + 26f, panel.y + 268f, panel.width - 52f, 26f), "GAMEPLAY", subtitle);
            bool nextControls = GUI.Toggle(new Rect(panel.x + 26f, panel.y + 300f, panel.width - 52f, 26f), showControls, "Show control hints");
            bool nextMinimap = GUI.Toggle(new Rect(panel.x + 26f, panel.y + 330f, panel.width - 52f, 26f), showMinimap, "Show mini-map");
            if (nextControls != showControls)
            {
                showControls = nextControls;
                PlayerPrefs.SetInt("SanVero.Settings.Controls", showControls ? 1 : 0);
                PlayerPrefs.Save();
            }
            if (nextMinimap != showMinimap)
            {
                showMinimap = nextMinimap;
                PlayerPrefs.SetInt("SanVero.Settings.Minimap", showMinimap ? 1 : 0);
                PlayerPrefs.Save();
            }
            if (GUI.Button(new Rect(w * 0.8f, h * 0.1f, w * 0.12f, 44f), "BACK", button)) mode = newsReturnMode;
        }

        private string QualityLabel()
        {
            string[] names = QualitySettings.names;
            return names.Length == 0 ? "DEFAULT" : names[Mathf.Clamp(qualityLevel, 0, names.Length - 1)].ToUpper();
        }

        private void ChangeQuality(int direction)
        {
            int count = QualitySettings.names.Length;
            if (count <= 0) return;
            qualityLevel = (qualityLevel + direction + count) % count;
            QualitySettings.SetQualityLevel(qualityLevel, true);
            PlayerPrefs.SetInt("SanVero.Settings.Quality", qualityLevel);
            PlayerPrefs.Save();
        }

        private void DrawGameplayHUD()
        {
            float w = Screen.width;
            float h = Screen.height;
            GUI.color = Color.white;

            Rect status = new Rect(w * 0.34f, 16f, w * 0.30f, 54f);
            Panel(status, new Color(0.025f, 0.055f, 0.075f, 0.82f));
            GUI.Label(new Rect(status.x + 14f, status.y + 6f, status.width * 0.38f, 24f),
                "SAN VERO  •  ALPHA 2", subtitle);
            GUI.Label(new Rect(status.x + status.width * 0.52f, status.y + 7f, status.width * 0.44f, 24f),
                "$" + (economy != null ? economy.Balance.ToString("N0") : "0") + "    " + WantedStars(), body);

            Rect health = new Rect(18f, h - 82f, 245f, 58f);
            Panel(health, new Color(0.025f, 0.055f, 0.075f, 0.86f));
            float hp = vitals != null ? vitals.Health / Mathf.Max(1f, vitals.MaximumHealth) : 1f;
            GUI.Label(new Rect(health.x + 12f, health.y + 5f, 90f, 20f), "HEALTH", subtitle);
            GUI.Label(new Rect(health.x + health.width - 58f, health.y + 5f, 46f, 20f),
                Mathf.RoundToInt(vitals != null ? vitals.Health : 100f) + "%", muted);
            GUI.color = new Color(0.15f, 0.18f, 0.2f, 1f);
            GUI.DrawTexture(new Rect(health.x + 12f, health.y + 31f, health.width - 24f, 13f), Texture2D.whiteTexture);
            GUI.color = hp > 0.3f ? new Color(0.25f, 0.82f, 0.56f) : new Color(0.95f, 0.36f, 0.25f);
            GUI.DrawTexture(new Rect(health.x + 12f, health.y + 31f, (health.width - 24f) * hp, 13f), Texture2D.whiteTexture);
            GUI.color = Color.white;

            if (showMinimap) DrawMiniMap(new Rect(w - 188f, 112f, 164f, 132f));
            DrawMissionCompass(new Rect(w * 0.39f, 82f, w * 0.22f, 34f));
            if (cityClock != null)
            {
                int hour = Mathf.FloorToInt(cityClock.CurrentHour);
                int minute = Mathf.FloorToInt((cityClock.CurrentHour - hour) * 60f);
                string weatherName = cityWeather != null ? cityWeather.CurrentWeather.ToString().ToUpper() : "CLEAR";
                GUI.Label(new Rect(w - 190f, 78f, 170f, 24f),
                    "CITY " + hour.ToString("00") + ":" + minute.ToString("00") + "  " + weatherName, muted);
            }
            float controlsY = h - 68f;
            if (GUI.Button(new Rect(w * 0.38f, controlsY, 82f, 46f), "MAP")) story?.ToggleMap();
            if (GUI.Button(new Rect(w * 0.38f + 90f, controlsY, 100f, 46f), "JOURNAL")) story?.ToggleJournal();
            if (GUI.Button(new Rect(w * 0.38f + 198f, controlsY, 82f, 46f), "HERO")) story?.ToggleHeroPanel();
            if (GUI.Button(new Rect(w * 0.38f + 288f, controlsY, 90f, 46f), "PAUSE"))
            {
                mode = ScreenMode.Pause;
                Time.timeScale = 0f;
                if (player != null) player.enabled = false;
                Cursor.lockState = CursorLockMode.None;
                Cursor.visible = true;
            }

            if (showControls)
                GUI.Label(new Rect(w - 310f, h - 38f, 290f, 24f), "WASD / LEFT STICK: MOVE   •   MOUSE / RIGHT: LOOK", muted);
            if (Time.time < toastUntil)
                GUI.Label(new Rect(w * 0.35f, h * 0.82f, w * 0.3f, 32f), toast, subtitle);
        }

        private void DrawMissionCompass(Rect rect)
        {
            if (player == null || story == null || story.CurrentObjectiveIndex >= 5) return;
            Vector3 offset = story.CurrentObjectivePosition - player.transform.position;
            float distance = offset.magnitude;
            Vector3 flatDirection = Vector3.ProjectOnPlane(offset, Vector3.up);
            float angle = Vector3.SignedAngle(player.transform.forward, flatDirection, Vector3.up);
            Panel(rect, new Color(0.025f, 0.055f, 0.075f, 0.78f));
            Matrix4x4 oldMatrix = GUI.matrix;
            GUIUtility.RotateAroundPivot(angle, new Vector2(rect.x + 18f, rect.y + 17f));
            GUI.Label(new Rect(rect.x + 8f, rect.y + 5f, 28f, 22f), "▲", subtitle);
            GUI.matrix = oldMatrix;
            GUI.Label(new Rect(rect.x + 36f, rect.y + 5f, rect.width - 44f, 22f),
                "MISSION  " + Mathf.RoundToInt(distance) + " m   •   " + Mathf.RoundToInt(angle) + "°", body);
        }

        private string WantedStars()
        {
            int stars = wanted != null ? wanted.Stars : 0;
            return "WANTED  " + new string('★', stars) + new string('☆', 5 - stars);
        }

        private void DrawMiniMap(Rect rect)
        {
            Panel(rect, new Color(0.025f, 0.055f, 0.075f, 0.9f));
            Rect map = new Rect(rect.x + 8f, rect.y + 8f, rect.width - 16f, rect.height - 16f);
            GUI.color = new Color(0.13f, 0.23f, 0.25f, 1f);
            GUI.DrawTexture(map, Texture2D.whiteTexture);
            GUI.color = new Color(0.48f, 0.56f, 0.54f, 1f);
            for (int i = 1; i < 5; i++)
            {
                GUI.DrawTexture(new Rect(map.x + map.width * i / 5f, map.y + 4f, 2f, map.height - 8f), Texture2D.whiteTexture);
                GUI.DrawTexture(new Rect(map.x + 4f, map.y + map.height * i / 5f, map.width - 8f, 2f), Texture2D.whiteTexture);
            }
            if (story != null && story.CurrentObjectiveIndex < 5)
            {
                Vector3 target = story.CurrentObjectivePosition;
                float tx = Mathf.InverseLerp(-180f, 180f, target.x);
                float ty = Mathf.InverseLerp(145f, -145f, target.z);
                GUI.color = new Color(1f, 0.76f, 0.25f);
                GUI.DrawTexture(new Rect(map.x + tx * map.width - 3f, map.y + ty * map.height - 3f, 7f, 7f), Texture2D.whiteTexture);
            }
            if (player != null)
            {
                float px = Mathf.InverseLerp(-180f, 180f, player.transform.position.x);
                float py = Mathf.InverseLerp(145f, -145f, player.transform.position.z);
                Vector2 marker = new Vector2(map.x + px * map.width, map.y + py * map.height);
                GUI.color = new Color(0.3f, 1f, 0.82f);
                Matrix4x4 oldMatrix = GUI.matrix;
                GUIUtility.RotateAroundPivot(player.transform.eulerAngles.y, marker);
                GUI.DrawTexture(new Rect(marker.x - 1f, marker.y - 12f, 2f, 10f), Texture2D.whiteTexture);
                GUI.matrix = oldMatrix;
                GUI.DrawTexture(new Rect(marker.x - 4f, marker.y - 4f, 8f, 8f), Texture2D.whiteTexture);
            }
            GUI.color = Color.white;
        }

        private void DrawPause()
        {
            GUI.color = new Color(0.01f, 0.025f, 0.04f, 0.84f);
            GUI.DrawTexture(new Rect(0f, 0f, Screen.width, Screen.height), Texture2D.whiteTexture);
            GUI.color = Color.white;
            Rect panel = new Rect(Screen.width * 0.32f, Screen.height * 0.2f, Screen.width * 0.36f, Screen.height * 0.62f);
            Panel(panel, new Color(0.035f, 0.075f, 0.1f, 0.98f));
            GUI.Label(new Rect(panel.x + 26f, panel.y + 18f, panel.width - 52f, 50f), "PAUSED", title);
            if (GUI.Button(new Rect(panel.x + 28f, panel.y + 92f, panel.width - 56f, 48f), "RESUME", button))
            {
                mode = ScreenMode.Playing;
                Time.timeScale = 1f;
                if (player != null) player.enabled = true;
                if (!Application.isMobilePlatform) { Cursor.lockState = CursorLockMode.Locked; Cursor.visible = false; }
            }
            if (GUI.Button(new Rect(panel.x + 28f, panel.y + 150f, panel.width - 56f, 48f), "SAVE GAME", button))
            {
                if (saves != null) saves.SaveSlot(0);
                ShowToast("Saved to slot 1");
            }
            if (GUI.Button(new Rect(panel.x + 28f, panel.y + 208f, panel.width - 56f, 48f), "NEWS / PATCH NOTES", button))
            {
                newsReturnMode = ScreenMode.Pause;
                mode = ScreenMode.News;
                Time.timeScale = 0f;
            }
            if (GUI.Button(new Rect(panel.x + 28f, panel.y + 266f, panel.width - 56f, 48f), "MAIN MENU", button))
            {
                if (player != null) player.enabled = false;
                world.ReturnToMainMenu();
                mode = ScreenMode.MainMenu;
            }
        }

        private void DrawBackdrop()
        {
            GUI.color = new Color(0.025f, 0.07f, 0.095f, 1f);
            GUI.DrawTexture(new Rect(0f, 0f, Screen.width, Screen.height), Texture2D.whiteTexture);
            GUI.color = new Color(0.08f, 0.24f, 0.26f, 0.65f);
            GUI.DrawTexture(new Rect(Screen.width * 0.52f, 0f, Screen.width * 0.48f, Screen.height), Texture2D.whiteTexture);
            GUI.color = new Color(0.02f, 0.1f, 0.14f, 0.85f);
            GUI.DrawTexture(new Rect(0f, Screen.height * 0.78f, Screen.width, Screen.height * 0.22f), Texture2D.whiteTexture);
            GUI.color = Color.white;
        }

        private void Panel(Rect rect, Color color)
        {
            Color old = GUI.color;
            GUI.color = color;
            GUI.DrawTexture(rect, Texture2D.whiteTexture);
            GUI.color = old;
        }

        private void ShowToast(string message)
        {
            toast = message;
            toastUntil = Time.time + 2.5f;
        }
    }
}
