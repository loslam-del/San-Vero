using System;
using UnityEngine;

namespace SanVero
{
    [Serializable]
    public sealed class SaveSlotData
    {
        public int schemaVersion;
        public int slot;
        public string savedAt;
        public Vector3 playerPosition;
        public float playerYaw;
        public int money;
        public float wantedHeat;
        public int campaignObjective;
        public int selectedHero;
        public bool secretRevealed;
        public float playerHealth;
        public Vector3 respawnPosition;
        public float respawnYaw;
        public float timeOfDay;
        public int sunnyFriendship;
        public int mikuFriendship;
    }

    /// <summary>Three independent local save slots for the single-player campaign.</summary>
    public sealed class SaveSlotSystem : MonoBehaviour
    {
        private bool menuOpen;
        private string notice = "No save loaded";
        public string LastNotice => notice;

        private void Update()
        {
            SanVeroWorldRoot world = GetComponent<SanVeroWorldRoot>();
            if (world != null && (!world.GameStarted || Time.timeScale <= 0f)) return;
            if (Input.GetKeyDown(KeyCode.F5)) SaveSlot(0);
            if (Input.GetKeyDown(KeyCode.F9)) LoadSlot(0);
            if (Input.GetKeyDown(KeyCode.K)) menuOpen = !menuOpen;
            if (Input.GetKeyDown(KeyCode.Escape)) menuOpen = false;
        }

        public int GetLatestSlotIndex()
        {
            int latest = -1;
            string latestStamp = string.Empty;
            for (int i = 0; i < 3; i++)
            {
                SaveSlotData data = GetSlot(i);
                if (data == null) continue;
                string stamp = data.savedAt ?? string.Empty;
                if (latest < 0 || string.CompareOrdinal(stamp, latestStamp) > 0)
                {
                    latest = i;
                    latestStamp = stamp;
                }
            }
            return latest;
        }

        public SaveSlotData GetSlot(int slot)
        {
            if (slot < 0 || slot > 2) return null;
            string json = PlayerPrefs.GetString(Key(slot), string.Empty);
            if (string.IsNullOrEmpty(json)) return null;
            try
            {
                SaveSlotData data = JsonUtility.FromJson<SaveSlotData>(json);
                if (data == null || data.schemaVersion < 1 || data.slot != slot) return null;
                if (!IsFinite(data.playerPosition.x) || !IsFinite(data.playerPosition.y) || !IsFinite(data.playerPosition.z)) return null;
                if (Mathf.Abs(data.playerPosition.x) > 10000f || Mathf.Abs(data.playerPosition.z) > 10000f) return null;
                return data;
            }
            catch { return null; }
        }

        public bool SaveSlot(int slot)
        {
            if (slot < 0 || slot > 2) { notice = "Invalid save slot"; return false; }
            FirstPersonController player = FindFirstObjectByType<FirstPersonController>();
            if (player == null) { notice = "Player not found"; return false; }
            if (player.IsInVehicle) { notice = "Exit the vehicle before saving"; return false; }
            PlayerVitalsSystem vitalsBeforeSave = FindFirstObjectByType<PlayerVitalsSystem>();
            if (vitalsBeforeSave != null && vitalsBeforeSave.IsDowned) { notice = "Wait until recovery is complete before saving"; return false; }
            var data = new SaveSlotData
            {
                schemaVersion = 3,
                slot = slot,
                savedAt = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss.fff"),
                playerPosition = player.transform.position,
                playerYaw = player.transform.eulerAngles.y,
                money = FindFirstObjectByType<EconomySystem>()?.Balance ?? 0,
                wantedHeat = FindFirstObjectByType<WantedSystem>()?.Heat ?? 0f,
                campaignObjective = StoryCampaignSystem.Instance != null ? StoryCampaignSystem.Instance.CurrentObjectiveIndex : 0,
                selectedHero = StoryCampaignSystem.Instance != null ? (int)StoryCampaignSystem.Instance.ActiveHero : 0,
                secretRevealed = StoryCampaignSystem.Instance != null && StoryCampaignSystem.Instance.IsSecretRevealed,
                playerHealth = FindFirstObjectByType<PlayerVitalsSystem>()?.Health ?? 100f,
                respawnPosition = FindFirstObjectByType<PlayerVitalsSystem>()?.RespawnPosition ?? player.transform.position,
                respawnYaw = FindFirstObjectByType<PlayerVitalsSystem>()?.RespawnYaw ?? player.transform.eulerAngles.y,
                timeOfDay = FindFirstObjectByType<DayNightCycle>()?.CurrentHour ?? 10.5f,
                sunnyFriendship = StoryCampaignSystem.Instance != null ? StoryCampaignSystem.Instance.SunnyFriendship : 0,
                mikuFriendship = StoryCampaignSystem.Instance != null ? StoryCampaignSystem.Instance.MikuFriendship : 0
            };
            PlayerPrefs.SetString(Key(slot), JsonUtility.ToJson(data));
            PlayerPrefs.Save();
            notice = "Saved slot " + (slot + 1);
            return true;
        }

        private static bool IsFinite(float value) => !float.IsNaN(value) && !float.IsInfinity(value);

        public void LoadSlot(int slot)
        {
            SaveSlotData data = GetSlot(slot);
            if (data == null) { notice = "Slot " + (slot + 1) + " is empty"; return; }
            FirstPersonController player = FindFirstObjectByType<FirstPersonController>();
            if (player == null) { notice = "Player not found"; return; }
            if (player.IsInVehicle) { notice = "Exit the vehicle before loading"; return; }
            CharacterController character = player.GetComponent<CharacterController>();
            if (character != null) character.enabled = false;
            player.transform.SetParent(null, true);
            player.transform.position = data.playerPosition;
            player.transform.rotation = Quaternion.Euler(0f, data.playerYaw, 0f);
            if (character != null) character.enabled = true;
            EconomySystem economy = FindFirstObjectByType<EconomySystem>();
            if (economy != null) economy.SetBalance(data.money);
            WantedSystem wanted = FindFirstObjectByType<WantedSystem>();
            if (wanted != null) wanted.SetHeat(data.wantedHeat);
            StoryCampaignSystem campaign = StoryCampaignSystem.Instance;
            if (campaign != null)
            {
                PlayerPrefs.SetInt("SanVero.Bond.Sunny", data.schemaVersion >= 2 ? data.sunnyFriendship : 0);
                PlayerPrefs.SetInt("SanVero.Bond.Miku", data.schemaVersion >= 2 ? data.mikuFriendship : 0);
                campaign.RestoreSaveState(data.campaignObjective, data.selectedHero, data.secretRevealed);
            }
            PlayerVitalsSystem vitals = FindFirstObjectByType<PlayerVitalsSystem>();
            if (vitals != null)
            {
                Vector3 checkpoint = data.schemaVersion >= 3 ? data.respawnPosition : player.transform.position;
                float checkpointYaw = data.schemaVersion >= 3 ? data.respawnYaw : player.transform.eulerAngles.y;
                vitals.SetRespawnPoint(checkpoint, checkpointYaw);
                vitals.SetHealth(data.schemaVersion >= 2 ? data.playerHealth : 100f);
            }
            DayNightCycle clock = FindFirstObjectByType<DayNightCycle>();
            if (clock != null) clock.SetTime(data.schemaVersion >= 2 ? data.timeOfDay : 10.5f);
            notice = "Loaded slot " + (slot + 1);
        }

        private string Key(int slot) => "SanVero.SaveSlot." + slot;

        private void OnGUI()
        {
            SanVeroWorldRoot world = GetComponent<SanVeroWorldRoot>();
            if (world != null && (!world.GameStarted || Time.timeScale <= 0f)) return;
            if (Application.isMobilePlatform && GUI.Button(new Rect(18f, 194f, 112f, 44f), "SAVES"))
                menuOpen = !menuOpen;
            if (!menuOpen) return;

            float width = Mathf.Min(520f, Screen.width - 32f);
            Rect panel = new Rect((Screen.width - width) * 0.5f, 80f, width, 310f);
            GUI.Box(panel, "SAN VERO — SAVE SLOTS");
            for (int i = 0; i < 3; i++)
            {
                SaveSlotData data = GetSlot(i);
                float y = panel.y + 48f + i * 76f;
                string description = data == null ? "Empty slot" : data.savedAt + "  •  $" + data.money;
                GUI.Label(new Rect(panel.x + 16f, y, width - 210f, 34f), "SLOT " + (i + 1) + "  " + description);
                if (GUI.Button(new Rect(panel.x + width - 184f, y, 78f, 42f), "SAVE")) SaveSlot(i);
                if (GUI.Button(new Rect(panel.x + width - 96f, y, 80f, 42f), "LOAD")) LoadSlot(i);
            }
            GUI.Label(new Rect(panel.x + 16f, panel.yMax - 38f, width - 32f, 26f), notice);
            if (GUI.Button(new Rect(panel.xMax - 90f, panel.yMax - 34f, 76f, 26f), "CLOSE")) menuOpen = false;
        }
    }
}
