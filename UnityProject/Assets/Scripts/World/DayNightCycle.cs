using UnityEngine;

namespace SanVero
{
    public sealed class DayNightCycle : MonoBehaviour
    {
        [SerializeField] private float fullDaySeconds = 1200f;
        private Light sun;
        private float timeOfDay = 10.5f;

        private void Awake()
        {
            var lightObject = GameObject.Find("San Vero Sun");
            if (lightObject != null) sun = lightObject.GetComponent<Light>();
        }

        private void Update()
        {
            timeOfDay = (timeOfDay + Time.deltaTime * 24f / Mathf.Max(60f, fullDaySeconds)) % 24f;
            UpdateLighting();
        }

        public float CurrentHour => timeOfDay;

        public void SetTime(float hour)
        {
            timeOfDay = Mathf.Repeat(hour, 24f);
            UpdateLighting();
        }

        private void UpdateLighting()
        {
            float angle = (timeOfDay / 24f) * 360f - 90f;
            if (sun != null)
            {
                sun.transform.rotation = Quaternion.Euler(angle, -32f, 0f);
                float daylight = Mathf.Clamp01(Mathf.Sin((timeOfDay - 6f) / 12f * Mathf.PI));
                sun.intensity = Mathf.Lerp(0.08f, 1.2f, daylight);
                sun.color = Color.Lerp(new Color(0.32f, 0.42f, 0.68f), new Color(1f, 0.9f, 0.76f), daylight);
            }
            RenderSettings.ambientLight = Color.Lerp(new Color(0.12f, 0.16f, 0.25f), new Color(0.62f, 0.65f, 0.68f),
                Mathf.Clamp01(Mathf.Sin((timeOfDay - 6f) / 12f * Mathf.PI)));
        }
    }
}
