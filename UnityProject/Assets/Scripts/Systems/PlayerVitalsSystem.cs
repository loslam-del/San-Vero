using UnityEngine;

namespace SanVero
{
    /// <summary>
    /// Player health, fall damage and a short non-graphic recovery/respawn flow.
    /// </summary>
    public sealed class PlayerVitalsSystem : MonoBehaviour
    {
        [SerializeField] private float maximumHealth = 100f;
        [SerializeField] private float respawnDelay = 3f;
        [SerializeField] private float respawnHealthFraction = 0.65f;

        private float health = 100f;
        private bool downed;
        private float respawnAt;
        private Vector3 respawnPosition;
        private float respawnYaw;
        private bool hasRespawnPoint;

        public float MaximumHealth => maximumHealth;
        public float Health => health;
        public bool IsDowned => downed;
        public Vector3 RespawnPosition => respawnPosition;
        public float RespawnYaw => respawnYaw;

        private void Start()
        {
            if (hasRespawnPoint) return;
            FirstPersonController player = FindFirstObjectByType<FirstPersonController>();
            if (player != null)
            {
                respawnPosition = player.transform.position;
                respawnYaw = player.transform.eulerAngles.y;
                hasRespawnPoint = true;
            }
        }

        public void ApplyDamage(float amount)
        {
            if (downed || amount <= 0f) return;
            health = Mathf.Clamp(health - amount, 0f, maximumHealth);
            if (health > 0f) return;

            downed = true;
            respawnAt = Time.time + Mathf.Max(0.5f, respawnDelay);
            FirstPersonController player = FindFirstObjectByType<FirstPersonController>();
            if (player != null) player.enabled = false;
        }

        public void Heal(float amount)
        {
            if (downed || amount <= 0f) return;
            health = Mathf.Clamp(health + amount, 0f, maximumHealth);
        }

        public void Restore()
        {
            bool wasDowned = downed;
            downed = false;
            health = maximumHealth;
            if (wasDowned)
            {
                FirstPersonController player = FindFirstObjectByType<FirstPersonController>();
                if (player != null) player.enabled = true;
            }
        }

        public void SetHealth(float value)
        {
            bool wasDowned = downed;
            health = Mathf.Clamp(value, 0f, maximumHealth);
            downed = health <= 0f;
            FirstPersonController player = FindFirstObjectByType<FirstPersonController>();
            if (downed)
            {
                respawnAt = Time.time + Mathf.Max(0.5f, respawnDelay);
                if (player != null) player.enabled = false;
            }
            else if (wasDowned && player != null)
            {
                player.enabled = true;
            }
        }

        public void SetRespawnPoint(Vector3 position, float yaw)
        {
            respawnPosition = position;
            respawnYaw = yaw;
            hasRespawnPoint = true;
        }

        private void Update()
        {
            if (!downed || Time.timeScale <= 0f) return;
            SanVeroWorldRoot world = FindFirstObjectByType<SanVeroWorldRoot>();
            if (world != null && !world.GameStarted) return;
            if (Time.time < respawnAt) return;

            FirstPersonController player = FindFirstObjectByType<FirstPersonController>();
            if (player != null)
            {
                player.TeleportTo(respawnPosition, respawnYaw);
                player.enabled = true;
            }
            health = Mathf.Clamp(maximumHealth * respawnHealthFraction, 1f, maximumHealth);
            downed = false;
        }

        private void OnGUI()
        {
            if (!downed) return;
            SanVeroWorldRoot world = FindFirstObjectByType<SanVeroWorldRoot>();
            if (world == null || !world.GameStarted || Time.timeScale <= 0f) return;
            GUI.color = new Color(0.015f, 0.025f, 0.04f, 0.78f);
            GUI.DrawTexture(new Rect(0f, 0f, Screen.width, Screen.height), Texture2D.whiteTexture);
            GUI.color = Color.white;
            GUIStyle heading = new GUIStyle(GUI.skin.label)
            {
                fontSize = Mathf.Clamp(Screen.height / 18, 22, 42),
                fontStyle = FontStyle.Bold,
                alignment = TextAnchor.MiddleCenter,
                normal = { textColor = Color.white }
            };
            GUI.Label(new Rect(0f, Screen.height * 0.39f, Screen.width, 56f), "TAKE A BREATHER", heading);
            GUI.Label(new Rect(0f, Screen.height * 0.49f, Screen.width, 36f),
                "You'll be back on your feet in a moment.", new GUIStyle(heading) { fontSize = 18, fontStyle = FontStyle.Normal });
        }
    }
}