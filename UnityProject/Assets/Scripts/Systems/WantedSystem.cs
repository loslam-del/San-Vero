using System;
using UnityEngine;

namespace SanVero
{
    /// <summary>
    /// Abstract wanted-level gameplay state. Police pursuit behaviours are implemented separately.
    /// </summary>
    public sealed class WantedSystem : MonoBehaviour
    {
        public const int MaximumStars = 5;
        [SerializeField] private float heatDecayPerSecond = 0.8f;
        [SerializeField] private float heatPerStar = 20f;

        public int Stars { get; private set; }
        public float Heat { get; private set; }
        public event Action<int> WantedLevelChanged;

        public void RegisterWantedEvent(int severity)
        {
            if (severity <= 0) return;
            Heat = Mathf.Clamp(Heat + severity * 12f, 0f, MaximumStars * heatPerStar);
            RecalculateStars();
        }

        public void SetHeat(float value)
        {
            Heat = Mathf.Clamp(value, 0f, MaximumStars * heatPerStar);
            RecalculateStars();
        }

        public void ReduceHeat(float amount)
        {
            Heat = Mathf.Max(0f, Heat - Mathf.Max(0f, amount));
            RecalculateStars();
        }

        private void Update()
        {
            if (Stars == 0 || Time.timeScale <= 0f) return;
            Heat = Mathf.Max(0f, Heat - heatDecayPerSecond * Time.deltaTime);
            RecalculateStars();
        }

        private void RecalculateStars()
        {
            int next = Mathf.Clamp(Mathf.CeilToInt(Heat / heatPerStar), 0, MaximumStars);
            if (next == Stars) return;
            Stars = next;
            WantedLevelChanged?.Invoke(Stars);
        }
    }
}
