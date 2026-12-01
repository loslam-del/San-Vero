using System;
using System.Collections.Generic;
using UnityEngine;

namespace SanVero
{
    public enum DeviceKind { Smartphone, HomeComputer }

    [Serializable]
    public sealed class DeviceApp
    {
        public string id;
        public string displayName;
        public float storageGB;
        public int minimumRamGB;
        public int minimumCpuTier;
        public int minimumGpuTier;
        public DeviceKind device;

        public DeviceApp(string id, string displayName, float storageGB, DeviceKind device,
            int minimumRamGB = 0, int minimumCpuTier = 0, int minimumGpuTier = 0)
        {
            this.id = id;
            this.displayName = displayName;
            this.storageGB = storageGB;
            this.device = device;
            this.minimumRamGB = minimumRamGB;
            this.minimumCpuTier = minimumCpuTier;
            this.minimumGpuTier = minimumGpuTier;
        }
    }

    [Serializable]
    public sealed class DeviceSaveData
    {
        public float phoneStorageGB = 256f;
        public float pcStorageGB = 512f;
        public int pcRamGB = 8;
        public int pcCpuTier = 1;
        public int pcGpuTier = 1;
        public float phoneCondition = 100f;
        public float pcCondition = 100f;
        public List<string> phoneApps = new List<string> { "map", "messages", "camera", "music", "bank" };
        public List<string> pcApps = new List<string> { "browser", "files" };
    }

    /// <summary>
    /// Data and compatibility rules for the in-world phone and home PC.
    /// Full interactive app screens are separate UI milestones.
    /// </summary>
    public sealed class DeviceSystem : MonoBehaviour
    {
        public const int RepairPrice = 180;
        public DeviceSaveData Data { get; private set; } = new DeviceSaveData();
        public event Action<string> Notice;

        private readonly Dictionary<string, DeviceApp> catalog = new Dictionary<string, DeviceApp>();

        private void Awake()
        {
            BuildCatalog();
            Load();
        }

        private void BuildCatalog()
        {
            Add(new DeviceApp("map", "Vero Maps", 0.35f, DeviceKind.Smartphone));
            Add(new DeviceApp("messages", "Vero Messages", 0.45f, DeviceKind.Smartphone));
            Add(new DeviceApp("camera", "Camera & Gallery", 2.4f, DeviceKind.Smartphone));
            Add(new DeviceApp("music", "Vero Music", 0.8f, DeviceKind.Smartphone));
            Add(new DeviceApp("market", "Vero Market", 0.7f, DeviceKind.Smartphone));
            Add(new DeviceApp("bank", "Vero Bank", 0.25f, DeviceKind.Smartphone));
            Add(new DeviceApp("contacts", "Contacts", 0.1f, DeviceKind.Smartphone));
            Add(new DeviceApp("calendar", "Calendar", 0.12f, DeviceKind.Smartphone));
            Add(new DeviceApp("notes", "Notes & Journal", 0.18f, DeviceKind.Smartphone));
            Add(new DeviceApp("weather", "Vero Weather", 0.22f, DeviceKind.Smartphone));
            Add(new DeviceApp("browser", "Vero Browser", 0.5f, DeviceKind.HomeComputer));
            Add(new DeviceApp("files", "File Explorer", 0.2f, DeviceKind.HomeComputer));
            Add(new DeviceApp("archive", "San Vero City Archive", 18f, DeviceKind.HomeComputer, 4, 1, 1));
            Add(new DeviceApp("video", "Vero Video Studio", 85f, DeviceKind.HomeComputer, 16, 2, 2));
            Add(new DeviceApp("evidence", "Evidence Lab", 42f, DeviceKind.HomeComputer, 8, 2, 1));
            Add(new DeviceApp("world_editor", "San Vero World Editor", 640f, DeviceKind.HomeComputer, 32, 4, 4));
        }

        public List<DeviceApp> GetCatalog(DeviceKind kind)
        {
            List<DeviceApp> result = new List<DeviceApp>();
            foreach (DeviceApp app in catalog.Values)
                if (app.device == kind) result.Add(app);
            result.Sort((a, b) => string.Compare(a.displayName, b.displayName, StringComparison.Ordinal));
            return result;
        }

        private void Add(DeviceApp app) => catalog[app.id] = app;

        public bool IsInstalled(string appId, DeviceKind kind)
        {
            List<string> installed = kind == DeviceKind.Smartphone ? Data.phoneApps : Data.pcApps;
            return installed.Contains(appId);
        }

        public float UsedStorage(DeviceKind kind)
        {
            float used = 0f;
            List<string> installed = kind == DeviceKind.Smartphone ? Data.phoneApps : Data.pcApps;
            foreach (string id in installed)
                if (catalog.TryGetValue(id, out DeviceApp app)) used += app.storageGB;
            return used;
        }

        public bool TryInstall(string appId)
        {
            if (!catalog.TryGetValue(appId, out DeviceApp app))
            {
                Notice?.Invoke("Приложение не найдено.");
                return false;
            }
            List<string> installed = app.device == DeviceKind.Smartphone ? Data.phoneApps : Data.pcApps;
            if (installed.Contains(appId)) return false;

            float capacity = app.device == DeviceKind.Smartphone ? Data.phoneStorageGB : Data.pcStorageGB;
            if (UsedStorage(app.device) + app.storageGB > capacity)
            {
                Notice?.Invoke("Недостаточно места в памяти устройства.");
                return false;
            }
            if (app.device == DeviceKind.HomeComputer &&
                (Data.pcRamGB < app.minimumRamGB || Data.pcCpuTier < app.minimumCpuTier || Data.pcGpuTier < app.minimumGpuTier))
            {
                Notice?.Invoke("Компьютер не соответствует системным требованиям программы.");
                return false;
            }

            installed.Add(appId);
            Save();
            Notice?.Invoke(app.displayName + " установлено.");
            return true;
        }

        public bool TryUninstall(string appId, DeviceKind kind)
        {
            List<string> installed = kind == DeviceKind.Smartphone ? Data.phoneApps : Data.pcApps;
            if (kind == DeviceKind.Smartphone && (appId == "map" || appId == "messages" || appId == "camera")) return false;
            bool removed = installed.Remove(appId);
            if (removed) Save();
            return removed;
        }

        public void UpgradePhoneStorage(float capacityGB)
        {
            if (capacityGB > Data.phoneStorageGB) { Data.phoneStorageGB = capacityGB; Save(); }
        }

        public void UpgradePcStorage(float capacityGB)
        {
            if (capacityGB > Data.pcStorageGB) { Data.pcStorageGB = capacityGB; Save(); }
        }

        public void UpgradePcRam(int ramGB)
        {
            if (ramGB > Data.pcRamGB) { Data.pcRamGB = ramGB; Save(); }
        }

        public void UpgradePcProcessor(int tier)
        {
            if (tier > Data.pcCpuTier) { Data.pcCpuTier = tier; Save(); }
        }

        public void UpgradePcGraphics(int tier)
        {
            if (tier > Data.pcGpuTier) { Data.pcGpuTier = tier; Save(); }
        }

        public void Damage(DeviceKind kind, float amount)
        {
            if (kind == DeviceKind.Smartphone) Data.phoneCondition = Mathf.Clamp(Data.phoneCondition - amount, 0f, 100f);
            else Data.pcCondition = Mathf.Clamp(Data.pcCondition - amount, 0f, 100f);
            Save();
        }

        public bool Repair(DeviceKind kind, ref int playerMoney)
        {
            if (playerMoney < RepairPrice) return false;
            playerMoney -= RepairPrice;
            if (kind == DeviceKind.Smartphone) Data.phoneCondition = 100f;
            else Data.pcCondition = 100f;
            Save();
            Notice?.Invoke("Устройство отремонтировано.");
            return true;
        }

        public bool Repair(DeviceKind kind, EconomySystem economy)
        {
            if (economy == null || !economy.TrySpend(RepairPrice)) return false;
            if (kind == DeviceKind.Smartphone) Data.phoneCondition = 100f;
            else Data.pcCondition = 100f;
            Save();
            Notice?.Invoke("Устройство отремонтировано.");
            return true;
        }

        private void Save()
        {
            PlayerPrefs.SetString("SanVero.Devices", JsonUtility.ToJson(Data));
            PlayerPrefs.Save();
        }

        private void Load()
        {
            string json = PlayerPrefs.GetString("SanVero.Devices", string.Empty);
            if (!string.IsNullOrEmpty(json))
            {
                try { Data = JsonUtility.FromJson<DeviceSaveData>(json) ?? new DeviceSaveData(); }
                catch { Data = new DeviceSaveData(); }
            }
        }
    }
}
