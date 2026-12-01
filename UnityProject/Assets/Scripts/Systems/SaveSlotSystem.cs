using System;
using UnityEngine;

namespace SanVero
{
    [Serializable]
    public sealed class SaveSlotData
    {
        public int slot;
        public string savedAt;
        public Vector3 playerPosition;
        public float playerYaw;
        public int money;
        public float wantedHeat;
    }

    /// <summary>Three independent local save slots for the single-player campaign.</summary>
    public sealed class SaveSlotSystem : MonoBehaviour
    {
        private bool menuOpen;
        private string notice = "No save loaded";

        private void Update()
        {
            if (Input.GetKeyDown(KeyCode.F5)) SaveSlot(0);
            if (Input.GetKeyDown(KeyCode.F9)) LoadSlot(0);
            if (Input.GetKeyDown(KeyCode.K)) menuOpen = !menuOpen;
            if (Input.GetKeyDown(KeyCode.Escape)) menuOpen = false;
        }

        public SaveSlotData GetSlot(int slot)
        {
            if (slot < 0 || slot > 2) return null;
            string json = PlayerPrefs.GetString(Key(slot), string.Empty);
            if (string.IsNullOrEmpty(json)) return null;
            try { return JsonUtility.FromJson<SaveSlotData>(json); }
            catch { return null; }
        }

        public void SaveSlot(int slot)
        {
            if (slot < 0 || slot > 2) return;
            FirstPersonController player = FindFirstObjectByType<FirstPersonController>();
            if (player == null) { notice = "Player not found"; return; }
            if (player.IsInVehicle) { notice = "Exit the vehicle before saving"; return; }
            var data = new SaveSlotData
            {
                slot = slot,
                savedAt = DateTime.Now.ToString("yyyy-MM-dd HH:mm"),
                playerPosition = player.transform.position,
                playerYaw = player.transform.eulerAngles.y,
                money = FindFirstObjectByType<EconomySystem>()?.Balance ?? 0,
                wantedHeat = FindFirstObjectByType<WantedSystem>()?.Heat ?? 0f
            };
            PlayerPrefs.SetString(Key(slot), JsonUtility.ToJson(data));
            PlayerPrefs.Save();
            notice = "Saved slot " + (slot + 1);
        }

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
            notice = "Loaded slot " + (slot + 1);
        }

        private string Key(int slot) => "SanVero.SaveSlot." + slot;

        private void OnGUI()
        {
            SanVeroWorldRoot world = GetComponent<SanVeroWorldRoot>();
            if (world != null && !world.GameStarted) return;
            if (Application.isMobilePlatform && GUI.Button(new Rect(Screen.width - 132f, 20f, 112f, 52f), "SAVES"))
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
