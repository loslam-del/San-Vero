using UnityEngine;

namespace SanVero
{
    public enum HeroIdentity { Niko, Sunny, Miku }

    public sealed class StoryCampaignSystem : MonoBehaviour
    {
        public static StoryCampaignSystem Instance { get; private set; }

        private readonly string[] heroNames = { "Niko", "Sunny", "Miku" };
        private readonly string[] heroTraits =
        {
            "Balanced explorer — steady movement and a reliable focus ability.",
            "Agile explorer — faster movement and a short forward dash.",
            "Observant explorer — can reveal hidden clues and secret markers."
        };

        private readonly Vector3[] objectivePositions =
        {
            new Vector3(-8f, 0f, -21f),
            new Vector3(9f, 0f, -21f),
            new Vector3(-72f, 0f, -55f),
            new Vector3(42f, 0f, -94f),
            new Vector3(-92f, -10f, -78f)
        };

        private readonly string[] objectiveNames =
        {
            "Find Sunny at the plaza",
            "Talk to Miku",
            "Inspect the strange notice in Old Town",
            "Reach the sealed metro entrance",
            "Investigate the signal beneath the city"
        };

        private readonly string[] objectiveDescriptions =
        {
            "Sunny said he found something unusual near the fountain. Meet him at the central plaza.",
            "Miku has been collecting reports about the abandoned mine. Find her and compare notes.",
            "A faded notice in Old Town mentions a metro service that officially never existed.",
            "The old metro entrance is sealed. Look for signs of recent activity nearby.",
            "A strange signal is coming from below the city. The mine story may be more than a rumour."
        };

        private int objectiveIndex;
        private bool campaignStarted;
        private bool journalOpen;
        private bool mapOpen;
        private bool heroPanelOpen;
        private bool secretRevealed;
        private int sunnyFriendship;
        private int mikuFriendship;
        private float sunnyTalkReady;
        private float mikuTalkReady;
        private float focusUntil;
        private HeroIdentity activeHero = HeroIdentity.Niko;
        private FirstPersonController player;
        private Transform actorsRoot;
        private GameObject hiddenSignalObject;
        private GUIStyle titleStyle;
        private GUIStyle bodyStyle;
        private GUIStyle smallStyle;

        public HeroIdentity ActiveHero => activeHero;
        public bool IsSecretRevealed => secretRevealed;
        public string CurrentObjective => objectiveIndex >= objectiveNames.Length ? "Chapter 1 complete" : objectiveNames[objectiveIndex];
        public int CurrentObjectiveIndex => objectiveIndex;
        public int SunnyFriendship => sunnyFriendship;
        public int MikuFriendship => mikuFriendship;
        public Vector3 CurrentObjectivePosition => objectiveIndex < objectivePositions.Length ? objectivePositions[objectiveIndex] : (player != null ? player.transform.position : Vector3.zero);
        public static void ResetCampaignProgress()
        {
            PlayerPrefs.DeleteKey("SanVero.Campaign.Objective");
            PlayerPrefs.DeleteKey("SanVero.Campaign.Started");
            PlayerPrefs.DeleteKey("SanVero.Campaign.Secret");
            PlayerPrefs.DeleteKey("SanVero.Bond.Sunny");
            PlayerPrefs.DeleteKey("SanVero.Bond.Miku");
            PlayerPrefs.SetInt("SanVero.Hero", 0);
            PlayerPrefs.Save();
            if (Instance != null)
            {
                Instance.objectiveIndex = 0;
                Instance.campaignStarted = false;
                Instance.secretRevealed = false;
                if (Instance.hiddenSignalObject != null) Instance.hiddenSignalObject.SetActive(false);
                Instance.sunnyFriendship = 0;
                Instance.mikuFriendship = 0;
                Instance.activeHero = HeroIdentity.Niko;
                Instance.notice = "New story started";
                Instance.ApplyHero();
            }
        }

        public void RestoreSaveState(int savedObjective, int savedHero, bool savedSecret)
        {
            objectiveIndex = Mathf.Clamp(savedObjective, 0, objectiveNames.Length);
            activeHero = (HeroIdentity)Mathf.Clamp(savedHero, 0, 2);
            secretRevealed = savedSecret;
            if (hiddenSignalObject != null) hiddenSignalObject.SetActive(secretRevealed);
            sunnyFriendship = Mathf.Clamp(PlayerPrefs.GetInt("SanVero.Bond.Sunny", sunnyFriendship), 0, 100);
            mikuFriendship = Mathf.Clamp(PlayerPrefs.GetInt("SanVero.Bond.Miku", mikuFriendship), 0, 100);
            campaignStarted = objectiveIndex > 0;
            PlayerPrefs.SetInt("SanVero.Campaign.Objective", objectiveIndex);
            PlayerPrefs.SetInt("SanVero.Campaign.Started", campaignStarted ? 1 : 0);
            PlayerPrefs.SetInt("SanVero.Campaign.Secret", secretRevealed ? 1 : 0);
            PlayerPrefs.SetInt("SanVero.Hero", (int)activeHero);
            PlayerPrefs.Save();
            ApplyHero();
            notice = "Campaign progress restored";
        }

        public void ToggleMap() => mapOpen = !mapOpen;
        public void ToggleJournal() => journalOpen = !journalOpen;
        public void ToggleHeroPanel() => heroPanelOpen = !heroPanelOpen;

        private void Awake()
        {
            Instance = this;
            objectiveIndex = Mathf.Clamp(PlayerPrefs.GetInt("SanVero.Campaign.Objective", 0), 0, objectiveNames.Length);
            campaignStarted = PlayerPrefs.GetInt("SanVero.Campaign.Started", 0) == 1;
            secretRevealed = PlayerPrefs.GetInt("SanVero.Campaign.Secret", 0) == 1;
            sunnyFriendship = Mathf.Clamp(PlayerPrefs.GetInt("SanVero.Bond.Sunny", 0), 0, 100);
            mikuFriendship = Mathf.Clamp(PlayerPrefs.GetInt("SanVero.Bond.Miku", 0), 0, 100);
            activeHero = (HeroIdentity)Mathf.Clamp(PlayerPrefs.GetInt("SanVero.Hero", 0), 0, 2);
        }

        public void Build(Transform parent)
        {
            player = FindFirstObjectByType<FirstPersonController>();
            actorsRoot = new GameObject("Story Cast and Quest Objects").transform;
            actorsRoot.SetParent(parent, false);

            CreateActor("Sunny", new Vector3(-8f, 0f, -21f), new Color(0.96f, 0.68f, 0.22f), new Color(0.18f, 0.55f, 0.77f), 1.0f);
            CreateActor("Miku", new Vector3(9f, 0f, -21f), new Color(0.92f, 0.38f, 0.62f), new Color(0.25f, 0.72f, 0.82f), 1.05f);
            CreateQuestObject("Old Town notice", new Vector3(-72f, 1.15f, -55f), new Color(0.88f, 0.78f, 0.52f), "NOTICE");
            CreateQuestObject("Sealed metro terminal", new Vector3(42f, 1.2f, -94f), new Color(0.22f, 0.58f, 0.72f), "METRO");
            CreateUndergroundChamber();
            hiddenSignalObject = CreateQuestObject("Underground signal", new Vector3(-92f, -8.5f, -78f), new Color(0.45f, 0.78f, 0.88f), "SIGNAL");
            hiddenSignalObject.SetActive(secretRevealed);
            if (player == null) player = FindFirstObjectByType<FirstPersonController>();
            ApplyHero();
        }

        private void CreateUndergroundChamber()
        {
            GameObject chamber = new GameObject("Underground Metro Chamber");
            chamber.transform.SetParent(actorsRoot, false);
            GameObject floor = GameObject.CreatePrimitive(PrimitiveType.Cube);
            floor.name = "Concrete platform";
            floor.transform.SetParent(chamber.transform, false);
            floor.transform.position = new Vector3(-92f, -10f, -82f);
            floor.transform.localScale = new Vector3(24f, 1f, 34f);
            SetColor(floor, new Color(0.24f, 0.29f, 0.32f));
            for (int i = 0; i < 4; i++)
            {
                GameObject pillar = GameObject.CreatePrimitive(PrimitiveType.Cube);
                pillar.name = "Station support";
                pillar.transform.SetParent(chamber.transform, false);
                pillar.transform.position = new Vector3(-102f + i * 6.7f, -5.7f, -95f);
                pillar.transform.localScale = new Vector3(0.8f, 8f, 0.8f);
                SetColor(pillar, new Color(0.36f, 0.4f, 0.42f));
            }
            GameObject lightObject = new GameObject("Underground station lighting");
            lightObject.transform.SetParent(chamber.transform, false);
            lightObject.transform.position = new Vector3(-92f, -3.2f, -82f);
            Light light = lightObject.AddComponent<Light>();
            light.type = LightType.Point;
            light.range = 34f;
            light.intensity = 2.2f;
            light.color = new Color(0.38f, 0.72f, 0.9f);
        }

        private void CreateActor(string actorName, Vector3 position, Color skin, Color clothing, float scale)
        {
            GameObject root = new GameObject("Story Character — " + actorName);
            root.transform.SetParent(actorsRoot, false);
            root.transform.position = position;
            root.transform.localScale = Vector3.one * scale;
            CapsuleCollider capsule = root.AddComponent<CapsuleCollider>();
            capsule.height = 1.75f;
            capsule.radius = 0.42f;
            capsule.center = new Vector3(0f, 0.88f, 0f);
            StoryActor actor = root.AddComponent<StoryActor>();
            actor.Initialize(this, actorName);

            MakePart(root.transform, PrimitiveType.Capsule, "Body", new Vector3(0f, 0.78f, 0f), new Vector3(0.52f, 0.72f, 0.34f), clothing);
            MakePart(root.transform, PrimitiveType.Sphere, "Head", new Vector3(0f, 1.48f, 0f), new Vector3(0.38f, 0.4f, 0.36f), skin);
            MakePart(root.transform, PrimitiveType.Capsule, "Left leg", new Vector3(-0.15f, 0.25f, 0f), new Vector3(0.16f, 0.48f, 0.17f), new Color(0.16f, 0.2f, 0.28f));
            MakePart(root.transform, PrimitiveType.Capsule, "Right leg", new Vector3(0.15f, 0.25f, 0f), new Vector3(0.16f, 0.48f, 0.17f), new Color(0.16f, 0.2f, 0.28f));
            MakePart(root.transform, PrimitiveType.Capsule, "Left arm", new Vector3(-0.34f, 0.86f, 0f), new Vector3(0.13f, 0.43f, 0.14f), skin).transform.localRotation = Quaternion.Euler(0f, 0f, -12f);
            MakePart(root.transform, PrimitiveType.Capsule, "Right arm", new Vector3(0.34f, 0.86f, 0f), new Vector3(0.13f, 0.43f, 0.14f), skin).transform.localRotation = Quaternion.Euler(0f, 0f, 12f);
            MakePart(root.transform, PrimitiveType.Sphere, "Hair", new Vector3(0f, 1.68f, -0.02f), new Vector3(0.42f, 0.2f, 0.4f), actorName == "Miku" ? new Color(0.28f, 0.17f, 0.28f) : new Color(0.25f, 0.2f, 0.16f));
            GameObject label = new GameObject("Name label");
            label.transform.SetParent(root.transform, false);
            label.transform.localPosition = new Vector3(0f, 2.15f, 0f);
            TextMesh text = label.AddComponent<TextMesh>();
            text.text = actorName;
            text.anchor = TextAnchor.MiddleCenter;
            text.alignment = TextAlignment.Center;
            text.characterSize = 0.11f;
            text.fontSize = 64;
            text.color = Color.white;
        }

        private GameObject CreateQuestObject(string objectName, Vector3 position, Color color, string labelText)
        {
            GameObject root = new GameObject("Quest Object — " + objectName);
            root.transform.SetParent(actorsRoot, false);
            root.transform.position = position;
            root.AddComponent<BoxCollider>().size = new Vector3(1.6f, 2.2f, 0.7f);
            StoryActor actor = root.AddComponent<StoryActor>();
            actor.Initialize(this, objectName);
            GameObject board = GameObject.CreatePrimitive(PrimitiveType.Cube);
            board.name = "Readable marker";
            board.transform.SetParent(root.transform, false);
            board.transform.localPosition = Vector3.zero;
            board.transform.localScale = new Vector3(1.5f, 1.7f, 0.16f);
            board.GetComponent<Collider>().enabled = false;
            SetColor(board, color);
            GameObject label = new GameObject("Marker text");
            label.transform.SetParent(root.transform, false);
            label.transform.localPosition = new Vector3(0f, 0f, -0.1f);
            TextMesh text = label.AddComponent<TextMesh>();
            text.text = labelText;
            text.anchor = TextAnchor.MiddleCenter;
            text.alignment = TextAlignment.Center;
            text.characterSize = 0.12f;
            text.fontSize = 64;
            text.color = new Color(0.08f, 0.12f, 0.16f);
            return root;
        }

        private GameObject MakePart(Transform parent, PrimitiveType type, string partName, Vector3 localPosition, Vector3 localScale, Color color)
        {
            GameObject part = GameObject.CreatePrimitive(type);
            part.name = partName;
            part.transform.SetParent(parent, false);
            part.transform.localPosition = localPosition;
            part.transform.localScale = localScale;
            Collider collider = part.GetComponent<Collider>();
            if (collider != null) Destroy(collider);
            SetColor(part, color);
            return part;
        }

        private void SetColor(GameObject target, Color color)
        {
            Renderer renderer = target.GetComponent<Renderer>();
            if (renderer == null) return;
            Material material = new Material(Shader.Find("Standard"));
            material.color = color;
            renderer.material = material;
        }

        public void Interact(string actorName)
        {
            if (!campaignStarted)
            {
                campaignStarted = true;
                PlayerPrefs.SetInt("SanVero.Campaign.Started", 1);
            }

            if (objectiveIndex >= objectiveNames.Length) return;
            bool valid = (objectiveIndex == 0 && actorName == "Sunny") ||
                         (objectiveIndex == 1 && actorName == "Miku") ||
                         (objectiveIndex == 2 && actorName == "Old Town notice") ||
                         (objectiveIndex == 3 && actorName == "Sealed metro terminal") ||
                         (objectiveIndex == 4 && actorName == "Underground signal" && secretRevealed);
            if (!valid)
            {
                if (actorName == "Sunny" || actorName == "Miku")
                {
                    bool isSunny = actorName == "Sunny";
                    float ready = isSunny ? sunnyTalkReady : mikuTalkReady;
                    if (Time.time < ready)
                    {
                        notice = actorName + " is busy. Come back in a moment.";
                        return;
                    }
                    int bond = isSunny
                        ? (sunnyFriendship = Mathf.Clamp(sunnyFriendship + 5, 0, 100))
                        : (mikuFriendship = Mathf.Clamp(mikuFriendship + 5, 0, 100));
                    if (isSunny) sunnyTalkReady = Time.time + 8f;
                    else mikuTalkReady = Time.time + 8f;
                    PlayerPrefs.SetInt(isSunny ? "SanVero.Bond.Sunny" : "SanVero.Bond.Miku", bond);
                    PlayerPrefs.Save();
                    FindFirstObjectByType<SkillProgression>()?.AddExperience(SkillKind.Observation, 3);
                    notice = bond >= 50
                        ? actorName + ": " + (isSunny ? "You can always count on me." : "I found another clue. Let's investigate together.")
                        : actorName + ": " + (isSunny ? "Good to see you! What's the plan?" : "I have a few more things to tell you.");
                    return;
                }
                notice = actorName == "Underground signal" && !secretRevealed
                    ? "The signal is hidden. Switch to Miku and use her observation ability."
                    : "This is interesting, but it is not the next story objective.";
                return;
            }

            if (actorName == "Sunny") sunnyFriendship = Mathf.Clamp(sunnyFriendship + 10, 0, 100);
            if (actorName == "Miku") mikuFriendship = Mathf.Clamp(mikuFriendship + 10, 0, 100);
            PlayerPrefs.SetInt("SanVero.Bond.Sunny", sunnyFriendship);
            PlayerPrefs.SetInt("SanVero.Bond.Miku", mikuFriendship);
            PlayerPrefs.Save();
            objectiveIndex++;
            if (actorName == "Sealed metro terminal" && player != null)
            {
                player.TeleportTo(new Vector3(-92f, -9.5f, -86f), 0f);
                notice = "Metro service restored temporarily. Follow the signal below the city.";
            }
            else if (actorName == "Underground signal" && player != null)
            {
                player.TeleportTo(new Vector3(46f, 1.1f, -88f), 180f);
                notice = "Chapter 1 complete — you found evidence of the abandoned mine.";
            }
            PlayerPrefs.SetInt("SanVero.Campaign.Objective", objectiveIndex);
            PlayerPrefs.Save();
            if (objectiveIndex >= objectiveNames.Length)
                notice = "Chapter 1 complete — the mystery beneath San Vero has only begun.";
            else if (actorName != "Sealed metro terminal")
                notice = "Objective complete: " + objectiveNames[objectiveIndex - 1];
        }

        public void SwitchHero()
        {
            activeHero = (HeroIdentity)(((int)activeHero + 1) % 3);
            PlayerPrefs.SetInt("SanVero.Hero", (int)activeHero);
            PlayerPrefs.Save();
            ApplyHero();
            notice = heroNames[(int)activeHero] + " selected — " + heroTraits[(int)activeHero];
        }

        private void ApplyHero()
        {
            if (player == null) player = FindFirstObjectByType<FirstPersonController>();
            if (player != null) player.SetHeroSpeedMultiplier(activeHero == HeroIdentity.Sunny ? 1.28f : 1f);
        }

        public void UseAbility()
        {
            if (player == null) player = FindFirstObjectByType<FirstPersonController>();
            if (player == null) return;

            if (activeHero == HeroIdentity.Sunny)
            {
                player.PerformDash(7.5f);
                notice = "Sunny's quick dash!";
            }
            else if (activeHero == HeroIdentity.Miku)
            {
                secretRevealed = true;
                if (hiddenSignalObject != null) hiddenSignalObject.SetActive(true);
                PlayerPrefs.SetInt("SanVero.Campaign.Secret", 1);
                PlayerPrefs.Save();
                focusUntil = Time.time + 8f;
                notice = "Miku noticed a hidden signal. A new marker is visible on the map.";
            }
            else
            {
                focusUntil = Time.time + 5f;
                notice = "Niko focuses — unknown story locations are revealed on the map for a moment.";
            }
        }

        private string notice = "Welcome to San Vero";
        private void Update()
        {
            SanVeroWorldRoot world = GetComponent<SanVeroWorldRoot>();
            if (world != null && (!world.GameStarted || Time.timeScale <= 0f)) return;
            if (Input.GetKeyDown(KeyCode.Tab)) SwitchHero();
            if (Input.GetKeyDown(KeyCode.F)) UseAbility();
            if (Input.GetKeyDown(KeyCode.M)) mapOpen = !mapOpen;
            if (Input.GetKeyDown(KeyCode.J)) journalOpen = !journalOpen;
            if (Input.GetKeyDown(KeyCode.H)) heroPanelOpen = !heroPanelOpen;
        }

        private void EnsureStyles()
        {
            if (titleStyle != null) return;
            titleStyle = new GUIStyle(GUI.skin.label) { fontSize = 22, fontStyle = FontStyle.Bold, normal = { textColor = Color.white } };
            bodyStyle = new GUIStyle(GUI.skin.label) { fontSize = 15, wordWrap = true, normal = { textColor = Color.white } };
            smallStyle = new GUIStyle(GUI.skin.label) { fontSize = 12, wordWrap = true, normal = { textColor = new Color(0.78f, 0.86f, 0.9f) } };
        }

        private void OnGUI()
        {
            SanVeroWorldRoot world = GetComponent<SanVeroWorldRoot>();
            if (world != null && (!world.GameStarted || Time.timeScale <= 0f)) return;
            EnsureStyles();
            float scale = Mathf.Clamp(Screen.width / 1100f, 0.72f, 1.15f);
            GUI.matrix = Matrix4x4.TRS(Vector3.zero, Quaternion.identity, new Vector3(scale, scale, 1f));
            float width = Screen.width / scale;
            float height = Screen.height / scale;

            GUI.color = new Color(0.035f, 0.07f, 0.1f, 0.82f);
            GUI.Box(new Rect(18f, 18f, 390f, 112f), GUIContent.none);
            GUI.color = Color.white;
            GUI.Label(new Rect(34f, 27f, 360f, 30f), "SAN VERO  /  " + heroNames[(int)activeHero].ToUpper(), titleStyle);
            string objective = objectiveIndex >= objectiveNames.Length ? "Chapter 1 complete" : objectiveNames[objectiveIndex];
            GUI.Label(new Rect(34f, 62f, 360f, 24f), "CURRENT OBJECTIVE", smallStyle);
            GUI.Label(new Rect(34f, 82f, 360f, 42f), objective, bodyStyle);

            if (GUI.Button(new Rect(width - 250f, 18f, 72f, 38f), "MAP [M]")) mapOpen = !mapOpen;
            if (GUI.Button(new Rect(width - 172f, 18f, 72f, 38f), "JOURNAL [J]")) journalOpen = !journalOpen;
            if (GUI.Button(new Rect(width - 94f, 18f, 76f, 38f), "HERO [H]")) heroPanelOpen = !heroPanelOpen;
            if (GUI.Button(new Rect(width - 250f, 62f, 108f, 36f), "SWITCH")) SwitchHero();
            if (GUI.Button(new Rect(width - 134f, 62f, 116f, 36f), "ABILITY")) UseAbility();
            GUI.Label(new Rect(20f, height - 34f, 560f, 24f), notice + "    |    Switch: TAB    Ability: F", smallStyle);

            if (mapOpen) DrawMap(width, height);
            if (journalOpen) DrawJournal(width, height);
            if (heroPanelOpen) DrawHeroPanel(width, height);
            GUI.matrix = Matrix4x4.identity;
        }

        private void DrawMap(float width, float height)
        {
            Rect panel = new Rect(width * 0.13f, height * 0.11f, width * 0.74f, height * 0.76f);
            GUI.color = new Color(0.025f, 0.055f, 0.08f, 0.97f);
            GUI.Box(panel, GUIContent.none);
            GUI.color = Color.white;
            GUI.Label(new Rect(panel.x + 22f, panel.y + 12f, 420f, 34f), "CITY MAP  —  SAN VERO", titleStyle);
            Rect map = new Rect(panel.x + 24f, panel.y + 58f, panel.width - 48f, panel.height - 100f);
            GUI.color = new Color(0.12f, 0.22f, 0.24f, 1f);
            GUI.Box(map, GUIContent.none);
            GUI.color = new Color(0.23f, 0.32f, 0.31f, 1f);
            GUI.Box(new Rect(map.x + map.width * 0.08f, map.y + map.height * 0.08f, map.width * 0.84f, map.height * 0.84f), GUIContent.none);
            GUI.color = new Color(0.38f, 0.43f, 0.42f, 1f);
            for (int i = 1; i < 6; i++)
            {
                GUI.DrawTexture(new Rect(map.x + map.width * i / 6f, map.y + 8f, 3f, map.height - 16f), Texture2D.whiteTexture);
                GUI.DrawTexture(new Rect(map.x + 8f, map.y + map.height * i / 6f, map.width - 16f, 3f), Texture2D.whiteTexture);
            }
            string[] districtLabels = { "OLD TOWN", "CITY CENTRE", "MARINA", "INDUSTRIAL", "SOUTH QUARTER" };
            for (int i = 0; i < districtLabels.Length; i++)
                GUI.Label(new Rect(map.x + 12f + (i % 2) * map.width * 0.47f, map.y + 14f + i * 31f, 180f, 22f), districtLabels[i], smallStyle);

            Vector3 current = player != null ? player.transform.position : Vector3.zero;
            DrawMapDot(map, current, new Color(0.3f, 0.95f, 0.78f), "YOU");
            for (int i = 0; i < objectivePositions.Length; i++)
            {
                if (i < objectiveIndex || (i > objectiveIndex && Time.time >= focusUntil) || (i == 4 && !secretRevealed)) continue;
                DrawMapDot(map, objectivePositions[i], i == objectiveIndex ? new Color(1f, 0.75f, 0.22f) : Color.white, i == objectiveIndex ? "!" : "•");
            }
            GUI.color = Color.white;
            GUI.Label(new Rect(panel.x + 24f, panel.yMax - 34f, panel.width - 130f, 24f), "Gold marker = current mission   •   Green = player   •   White = discovered", smallStyle);
            if (GUI.Button(new Rect(panel.xMax - 92f, panel.yMax - 42f, 72f, 30f), "CLOSE")) mapOpen = false;
        }

        private void DrawMapDot(Rect map, Vector3 world, Color color, string label)
        {
            float x = Mathf.InverseLerp(-180f, 180f, world.x);
            float y = Mathf.InverseLerp(145f, -145f, world.z);
            Rect dot = new Rect(map.x + x * map.width - 7f, map.y + y * map.height - 7f, 14f, 14f);
            GUI.color = color;
            GUI.DrawTexture(dot, Texture2D.whiteTexture);
            GUI.color = Color.white;
            GUI.Label(new Rect(dot.x + 10f, dot.y - 7f, 120f, 22f), label, smallStyle);
        }

        private void DrawJournal(float width, float height)
        {
            Rect panel = new Rect(width * 0.2f, height * 0.13f, width * 0.6f, height * 0.72f);
            GUI.color = new Color(0.035f, 0.06f, 0.09f, 0.97f);
            GUI.Box(panel, GUIContent.none);
            GUI.color = Color.white;
            GUI.Label(new Rect(panel.x + 24f, panel.y + 16f, 500f, 34f), "MISSION JOURNAL", titleStyle);
            GUI.Label(new Rect(panel.x + 24f, panel.y + 46f, panel.width - 48f, 22f),
                "FRIENDSHIP   SUNNY " + sunnyFriendship + "/100   •   MIKU " + mikuFriendship + "/100", smallStyle);
            for (int i = 0; i < objectiveNames.Length; i++)
            {
                float y = panel.y + 65f + i * 76f;
                string status = i < objectiveIndex ? "COMPLETED" : i == objectiveIndex ? "CURRENT" : "LOCKED";
                if (i == 4 && !secretRevealed && i >= objectiveIndex) status = "HIDDEN";
                GUI.Label(new Rect(panel.x + 26f, y, panel.width - 52f, 24f), (i + 1) + ". " + objectiveNames[i] + "   —   " + status, bodyStyle);
                GUI.Label(new Rect(panel.x + 44f, y + 25f, panel.width - 70f, 42f), objectiveDescriptions[i], smallStyle);
            }
            if (GUI.Button(new Rect(panel.xMax - 92f, panel.yMax - 42f, 72f, 30f), "CLOSE")) journalOpen = false;
        }

        private void DrawHeroPanel(float width, float height)
        {
            Rect panel = new Rect(width * 0.3f, height * 0.28f, width * 0.4f, height * 0.42f);
            GUI.color = new Color(0.035f, 0.06f, 0.09f, 0.97f);
            GUI.Box(panel, GUIContent.none);
            GUI.color = Color.white;
            GUI.Label(new Rect(panel.x + 22f, panel.y + 14f, panel.width - 44f, 34f), "PLAYABLE HEROES", titleStyle);
            for (int i = 0; i < 3; i++)
            {
                float y = panel.y + 62f + i * 70f;
                GUI.Label(new Rect(panel.x + 22f, y, panel.width - 145f, 24f), heroNames[i] + (i == (int)activeHero ? "  —  ACTIVE" : ""), bodyStyle);
                GUI.Label(new Rect(panel.x + 22f, y + 25f, panel.width - 150f, 34f), heroTraits[i], smallStyle);
                if (GUI.Button(new Rect(panel.xMax - 110f, y + 4f, 88f, 38f), i == (int)activeHero ? "ACTIVE" : "SELECT"))
                {
                    activeHero = (HeroIdentity)i;
                    PlayerPrefs.SetInt("SanVero.Hero", i);
                    PlayerPrefs.Save();
                    ApplyHero();
                }
            }
            if (GUI.Button(new Rect(panel.xMax - 92f, panel.yMax - 40f, 72f, 28f), "CLOSE")) heroPanelOpen = false;
        }
    }

    public sealed class StoryActor : MonoBehaviour
    {
        private StoryCampaignSystem campaign;
        private string actorName;

        public void Initialize(StoryCampaignSystem owner, string displayName)
        {
            campaign = owner;
            actorName = displayName;
        }

        public void Interact()
        {
            if (campaign == null) campaign = StoryCampaignSystem.Instance;
            if (campaign != null) campaign.Interact(actorName);
        }
    }
}
