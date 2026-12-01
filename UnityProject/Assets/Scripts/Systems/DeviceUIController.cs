using UnityEngine;

namespace SanVero
{
    /// <summary>
    /// Functional prototype UI for the in-world phone and home computer.
    /// Individual app experiences are implemented as separate milestones.
    /// </summary>
    public sealed class DeviceUIController : MonoBehaviour
    {
        private DeviceSystem devices;
        private EconomySystem economy;
        private bool phoneOpen;
        private bool pcOpen;
        private string notification = "Ready";

        private void Awake()
        {
            devices = GetComponent<DeviceSystem>();
            if (devices == null) devices = FindFirstObjectByType<DeviceSystem>();
            if (devices != null) devices.Notice += message => notification = message;
            economy = FindFirstObjectByType<EconomySystem>();
        }

        private void Update()
        {
            if (Input.GetKeyDown(KeyCode.Tab)) { phoneOpen = !phoneOpen; pcOpen = false; }
            if (Input.GetKeyDown(KeyCode.C)) { pcOpen = !pcOpen; phoneOpen = false; }
            if (Input.GetKeyDown(KeyCode.Escape)) { phoneOpen = false; pcOpen = false; }
        }

        private void OnGUI()
        {
            SanVeroWorldRoot world = GetComponent<SanVeroWorldRoot>();
            if (world != null && (!world.GameStarted || Time.timeScale <= 0f)) return;
            if (devices == null) return;
            GUIStyle button = new GUIStyle(GUI.skin.button) { fontSize = 17, fontStyle = FontStyle.Bold };
            GUIStyle label = new GUIStyle(GUI.skin.label) { fontSize = 16, normal = { textColor = Color.white } };

            if (GUI.Button(new Rect(18f, 140f, 118f, 48f), "PHONE", button))
            {
                phoneOpen = !phoneOpen;
                pcOpen = false;
            }
            if (GUI.Button(new Rect(144f, 140f, 118f, 48f), "HOME PC", button))
            {
                pcOpen = !pcOpen;
                phoneOpen = false;
            }

            if (phoneOpen) DrawPhone(label, button);
            if (pcOpen) DrawComputer(label, button);
        }

        private void DrawPhone(GUIStyle label, GUIStyle button)
        {
            float width = Mathf.Min(460f, Screen.width - 36f);
            Rect panel = new Rect(18f, 84f, width, Screen.height - 110f);
            GUI.Box(panel, "VERO PHONE  •  256 GB");
            GUI.Label(new Rect(panel.x + 18f, panel.y + 32f, width - 36f, 28f),
                "Storage: " + devices.UsedStorage(DeviceKind.Smartphone).ToString("0.0") +
                " / " + devices.Data.phoneStorageGB.ToString("0") + " GB", label);
            GUI.Label(new Rect(panel.x + 18f, panel.y + 62f, width - 36f, 28f),
                "Condition: " + devices.Data.phoneCondition.ToString("0") + "%    Money: $" + (economy != null ? economy.Balance : 0), label);
            if (GUI.Button(new Rect(panel.x + 18f, panel.y + 90f, 180f, 30f), "REPAIR  •  $180"))
            {
                if (devices.Repair(DeviceKind.Smartphone, economy)) notification = "Phone repaired";
                else notification = "Not enough money";
            }

            var apps = devices.GetCatalog(DeviceKind.Smartphone);
            float y = panel.y + 130f;
            foreach (DeviceApp app in apps)
            {
                bool installed = devices.IsInstalled(app.id, DeviceKind.Smartphone);
                GUI.Label(new Rect(panel.x + 18f, y, width - 190f, 30f),
                    app.displayName + "  •  " + app.storageGB.ToString("0.0") + " GB", label);
                string action = installed ? "OPEN" : "INSTALL";
                if (GUI.Button(new Rect(panel.x + width - 150f, y, 128f, 30f), action, button))
                {
                    if (!installed) devices.TryInstall(app.id);
                    else notification = app.displayName + " selected";
                }
                y += 34f;
                if (y > panel.yMax - 70f) break;
            }
            GUI.Label(new Rect(panel.x + 18f, panel.yMax - 58f, width - 36f, 24f), notification, label);
            if (GUI.Button(new Rect(panel.xMax - 92f, panel.yMax - 34f, 76f, 28f), "CLOSE")) phoneOpen = false;
        }

        private void DrawComputer(GUIStyle label, GUIStyle button)
        {
            float width = Mathf.Min(560f, Screen.width - 36f);
            Rect panel = new Rect(18f, 84f, width, Screen.height - 110f);
            GUI.Box(panel, "SAN VERO HOME COMPUTER");
            GUI.Label(new Rect(panel.x + 18f, panel.y + 32f, width - 36f, 26f),
                "SSD: " + devices.UsedStorage(DeviceKind.HomeComputer).ToString("0.0") +
                " / " + devices.Data.pcStorageGB.ToString("0") + " GB", label);
            GUI.Label(new Rect(panel.x + 18f, panel.y + 60f, width - 36f, 26f),
                "RAM: " + devices.Data.pcRamGB + " GB    CPU tier: " + devices.Data.pcCpuTier +
                "    GPU tier: " + devices.Data.pcGpuTier, label);
            GUI.Label(new Rect(panel.x + 18f, panel.y + 88f, width - 36f, 26f),
                "Condition: " + devices.Data.pcCondition.ToString("0") + "%    Money: $" + (economy != null ? economy.Balance : 0), label);
            if (GUI.Button(new Rect(panel.x + 18f, panel.y + 116f, 180f, 30f), "REPAIR  •  $180"))
            {
                if (devices.Repair(DeviceKind.HomeComputer, economy)) notification = "Computer repaired";
                else notification = "Not enough money";
            }

            var apps = devices.GetCatalog(DeviceKind.HomeComputer);
            float y = panel.y + 154f;
            foreach (DeviceApp app in apps)
            {
                bool installed = devices.IsInstalled(app.id, DeviceKind.HomeComputer);
                GUI.Label(new Rect(panel.x + 18f, y, width - 205f, 44f),
                    app.displayName + "  •  " + app.storageGB.ToString("0") + " GB\nRAM " +
                    app.minimumRamGB + " GB / CPU " + app.minimumCpuTier + " / GPU " + app.minimumGpuTier, label);
                if (GUI.Button(new Rect(panel.x + width - 166f, y, 144f, 36f), installed ? "INSTALLED" : "INSTALL", button) && !installed)
                    devices.TryInstall(app.id);
                y += 48f;
                if (y > panel.yMax - 92f) break;
            }

            float upgradeY = panel.yMax - 82f;
            if (GUI.Button(new Rect(panel.x + 18f, upgradeY, 112f, 36f), "SSD +256  $350") && economy != null && economy.TrySpend(350))
                devices.UpgradePcStorage(devices.Data.pcStorageGB + 256f);
            if (GUI.Button(new Rect(panel.x + 138f, upgradeY, 112f, 36f), "RAM +8  $500") && economy != null && economy.TrySpend(500))
                devices.UpgradePcRam(devices.Data.pcRamGB + 8);
            if (GUI.Button(new Rect(panel.x + 258f, upgradeY, 112f, 36f), "CPU +1  $900") && economy != null && economy.TrySpend(900))
                devices.UpgradePcProcessor(devices.Data.pcCpuTier + 1);
            if (GUI.Button(new Rect(panel.x + 378f, upgradeY, 112f, 36f), "GPU +1  $900") && economy != null && economy.TrySpend(900))
                devices.UpgradePcGraphics(devices.Data.pcGpuTier + 1);
            GUI.Label(new Rect(panel.x + 18f, panel.yMax - 42f, width - 120f, 24f), notification, label);
            if (GUI.Button(new Rect(panel.xMax - 92f, panel.yMax - 34f, 76f, 28f), "CLOSE")) pcOpen = false;
        }
    }
}
