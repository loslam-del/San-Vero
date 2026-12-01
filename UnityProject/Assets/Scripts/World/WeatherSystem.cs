using UnityEngine;

namespace SanVero
{
    public enum SanVeroWeather { Clear, Rain, Fog, Thunderstorm }

    /// <summary>Lightweight local weather controller for the first city slice.</summary>
    public sealed class WeatherSystem : MonoBehaviour
    {
        [SerializeField] private float minimumWeatherMinutes = 4f;
        [SerializeField] private float maximumWeatherMinutes = 9f;
        private SanVeroWeather currentWeather = SanVeroWeather.Clear;
        private ParticleSystem rain;
        private ParticleSystemRenderer rainRenderer;
        private Light lightning;
        private Transform player;
        private float nextWeatherChange;
        private float nextLightning;
        private string weatherLabel = "CLEAR";

        public SanVeroWeather CurrentWeather => currentWeather;

        private void Awake()
        {
            player = FindFirstObjectByType<FirstPersonController>()?.transform;
            CreateRain();
            var lightningObject = new GameObject("Distant Lightning");
            lightning = lightningObject.AddComponent<Light>();
            lightning.type = LightType.Directional;
            lightning.color = new Color(0.72f, 0.82f, 1f);
            lightning.intensity = 0f;
            lightningObject.transform.rotation = Quaternion.Euler(35f, 120f, 0f);
            nextWeatherChange = Time.time + Random.Range(60f, 120f);
            nextLightning = Time.time + 18f;
            ApplyWeather(SanVeroWeather.Clear);
        }

        private void Update()
        {
            if (Time.time >= nextWeatherChange)
            {
                SanVeroWeather next = (SanVeroWeather)Random.Range(0, 4);
                ApplyWeather(next);
                nextWeatherChange = Time.time + Random.Range(minimumWeatherMinutes, maximumWeatherMinutes) * 60f;
            }

            if (rain != null && player != null)
                rain.transform.position = player.position + Vector3.up * 18f;

            if (currentWeather == SanVeroWeather.Thunderstorm && Time.time >= nextLightning)
            {
                lightning.intensity = Random.Range(1.5f, 3.5f);
                nextLightning = Time.time + Random.Range(12f, 28f);
            }
            else if (lightning != null && lightning.intensity > 0f)
            {
                lightning.intensity = Mathf.MoveTowards(lightning.intensity, 0f, Time.deltaTime * 8f);
            }
        }

        public void ApplyWeather(SanVeroWeather weather)
        {
            currentWeather = weather;
            bool wet = weather == SanVeroWeather.Rain || weather == SanVeroWeather.Thunderstorm;
            if (rain != null)
            {
                if (wet && !rain.isPlaying) rain.Play();
                if (!wet && rain.isPlaying) rain.Stop(true, ParticleSystemStopBehavior.StopEmitting);
            }

            RenderSettings.fog = weather == SanVeroWeather.Fog || weather == SanVeroWeather.Thunderstorm;
            RenderSettings.fogColor = weather == SanVeroWeather.Fog
                ? new Color(0.56f, 0.63f, 0.67f)
                : new Color(0.28f, 0.34f, 0.42f);
            RenderSettings.fogDensity = weather == SanVeroWeather.Fog ? 0.0065f :
                weather == SanVeroWeather.Thunderstorm ? 0.0028f : 0.0014f;

            switch (weather)
            {
                case SanVeroWeather.Clear: weatherLabel = "CLEAR"; break;
                case SanVeroWeather.Rain: weatherLabel = "RAIN"; break;
                case SanVeroWeather.Fog: weatherLabel = "FOG"; break;
                case SanVeroWeather.Thunderstorm: weatherLabel = "THUNDERSTORM"; break;
            }
        }

        private void CreateRain()
        {
            var rainObject = new GameObject("Rain Particle Field");
            rainObject.transform.SetParent(transform, false);
            rain = rainObject.AddComponent<ParticleSystem>();
            var main = rain.main;
            main.loop = true;
            main.playOnAwake = false;
            main.startLifetime = 2.2f;
            main.startSpeed = 0f;
            main.startSize = 0.055f;
            main.startColor = new Color(0.72f, 0.82f, 0.9f, 0.72f);
            main.maxParticles = 7000;
            var emission = rain.emission;
            emission.rateOverTime = 1700f;
            var shape = rain.shape;
            shape.shapeType = ParticleSystemShapeType.Box;
            shape.scale = new Vector3(180f, 1f, 180f);
            var velocity = rain.velocityOverLifetime;
            velocity.enabled = true;
            velocity.space = ParticleSystemSimulationSpace.Local;
            velocity.x = new ParticleSystem.MinMaxCurve(0.8f);
            velocity.y = new ParticleSystem.MinMaxCurve(-22f);
            velocity.z = new ParticleSystem.MinMaxCurve(0.2f);
            rainRenderer = rain.GetComponent<ParticleSystemRenderer>();
            rainRenderer.renderMode = ParticleSystemRenderMode.Stretch;
            rainRenderer.lengthScale = 4f;
            rainRenderer.velocityScale = 0.1f;
        }

        private void OnGUI()
        {
            SanVeroWorldRoot world = FindFirstObjectByType<SanVeroWorldRoot>();
            if (world != null && (!world.GameStarted || Time.timeScale <= 0f)) return;
            GUI.color = new Color(1f, 1f, 1f, 0.85f);
            GUI.Label(new Rect(Screen.width - 190f, 18f, 176f, 28f), weatherLabel);
            GUI.color = Color.white;
        }
    }
}
