using System;
using System.Collections.Generic;
using UnityEngine;

namespace SanVero
{
    public enum SkillKind { Strength, Speed, Endurance, Agility, Driving, Observation }

    [Serializable]
    public sealed class SkillProgress
    {
        public SkillKind skill;
        public int level = 1;
        public int experience;
    }

    [Serializable]
    public sealed class SkillSaveData
    {
        public List<SkillProgress> skills = new List<SkillProgress>();
    }

    /// <summary>Skill-led character attributes. No mandatory hunger or sleep penalties.</summary>
    public sealed class SkillProgression : MonoBehaviour
    {
        public event Action<SkillKind, int> LevelUp;
        private SkillSaveData data = new SkillSaveData();

        private void Awake()
        {
            foreach (SkillKind kind in Enum.GetValues(typeof(SkillKind)))
                if (Find(kind) == null) data.skills.Add(new SkillProgress { skill = kind });
            Load();
        }

        public int GetLevel(SkillKind kind)
        {
            SkillProgress item = Find(kind);
            return item == null ? 1 : item.level;
        }

        public int ExperienceToNextLevel(SkillKind kind)
        {
            SkillProgress item = Find(kind);
            if (item == null) return 100;
            return 100 + (item.level - 1) * 60;
        }

        public void AddExperience(SkillKind kind, int amount)
        {
            if (amount <= 0) return;
            SkillProgress item = Find(kind);
            if (item == null)
            {
                item = new SkillProgress { skill = kind };
                data.skills.Add(item);
            }

            item.experience += amount;
            while (item.experience >= ExperienceToNextLevel(kind))
            {
                item.experience -= ExperienceToNextLevel(kind);
                item.level = Mathf.Min(50, item.level + 1);
                LevelUp?.Invoke(kind, item.level);
                if (item.level >= 50) { item.experience = 0; break; }
            }
            Save();
        }

        public float AttributeMultiplier(SkillKind kind)
        {
            return 1f + (GetLevel(kind) - 1) * 0.035f;
        }

        private SkillProgress Find(SkillKind kind) => data.skills.Find(x => x.skill == kind);

        private void Save()
        {
            PlayerPrefs.SetString("SanVero.Skills", JsonUtility.ToJson(data));
            PlayerPrefs.Save();
        }

        private void Load()
        {
            string json = PlayerPrefs.GetString("SanVero.Skills", string.Empty);
            if (string.IsNullOrEmpty(json)) return;
            try
            {
                SkillSaveData loaded = JsonUtility.FromJson<SkillSaveData>(json);
                if (loaded != null && loaded.skills != null) data = loaded;
            }
            catch { /* Keep safe default progression if a save is damaged. */ }

            foreach (SkillKind kind in Enum.GetValues(typeof(SkillKind)))
                if (Find(kind) == null) data.skills.Add(new SkillProgress { skill = kind });
        }
    }
}
