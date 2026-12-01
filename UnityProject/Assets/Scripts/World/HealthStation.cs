using UnityEngine;

namespace SanVero
{
    /// <summary>First-aid kiosk: a small paid health recovery interaction in the central plaza.</summary>
    public sealed class HealthStation : MonoBehaviour
    {
        private const int TreatmentCost = 25;
        private const float TreatmentAmount = 40f;
        private string notice = string.Empty;
        private float noticeUntil;

        public static GameObject Create(Transform parent, Vector3 position)
        {
            GameObject root = new GameObject("San Vero First Aid Kiosk");
            root.transform.SetParent(parent, false);
            root.transform.localPosition = position;

            BoxCollider interaction = root.AddComponent<BoxCollider>();
            interaction.center = new Vector3(0f, 1.05f, 0f);
            interaction.size = new Vector3(2.6f, 2.2f, 1.5f);

            Part(root.transform, "Kiosk Body", new Vector3(0f, 1.05f, 0f),
                new Vector3(2.2f, 2.1f, 1.2f), new Color(0.88f, 0.91f, 0.88f));
            Part(root.transform, "Kiosk Roof", new Vector3(0f, 2.16f, 0f),
                new Vector3(2.45f, 0.16f, 1.4f), new Color(0.12f, 0.42f, 0.48f));
            Part(root.transform, "Medical Cross Vertical", new Vector3(0f, 1.48f, -0.62f),
                new Vector3(0.28f, 0.86f, 0.08f), new Color(0.82f, 0.16f, 0.14f));
            Part(root.transform, "Medical Cross Horizontal", new Vector3(0f, 1.48f, -0.67f),
                new Vector3(0.86f, 0.28f, 0.08f), new Color(0.82f, 0.16f, 0.14f));

            GameObject label = new GameObject("First Aid Kiosk Label");
            label.transform.SetParent(root.transform, false);
            label.transform.localPosition = new Vector3(0f, 2.55f, -0.05f);
            label.transform.localRotation = Quaternion.Euler(0f, 180f, 0f);
            TextMesh text = label.AddComponent<TextMesh>();
            text.text = "FIRST AID  •  $25";
            text.anchor = TextAnchor.MiddleCenter;
            text.alignment = TextAlignment.Center;
            text.fontSize = 48;
            text.characterSize = 0.12f;
            text.color = new Color(0.08f, 0.18f, 0.2f);
            root.AddComponent<HealthStation>();
            return root;
        }

        private static void Part(Transform parent, string name, Vector3 position, Vector3 scale, Color color)
        {
            GameObject part = GameObject.CreatePrimitive(PrimitiveType.Cube);
            part.name = name;
            part.transform.SetParent(parent, false);
            part.transform.localPosition = position;
            part.transform.localScale = scale;
            Collider collider = part.GetComponent<Collider>();
            if (collider != null) Object.Destroy(collider);
            part.GetComponent<Renderer>().sharedMaterial = BuildingArchitect.CreateMaterial(color);
        }

        public void Interact()
        {
            PlayerVitalsSystem vitals = FindFirstObjectByType<PlayerVitalsSystem>();
            if (vitals == null) { Notify("Medical service unavailable"); return; }
            if (vitals.IsDowned) return;
            if (vitals.Health >= vitals.MaximumHealth - 0.01f) { Notify("You're already at full health"); return; }

            EconomySystem economy = FindFirstObjectByType<EconomySystem>();
            if (economy == null || !economy.TrySpend(TreatmentCost))
            {
                Notify("Treatment costs $25 — not enough money");
                return;
            }

            vitals.Heal(TreatmentAmount);
            vitals.SetRespawnPoint(transform.position + new Vector3(0f, 1.1f, -4f), 0f);
            Notify("Treatment complete  •  +40 health  •  checkpoint set");
        }

        private void Notify(string message)
        {
            notice = message;
            noticeUntil = Time.time + 2.5f;
        }

        private void OnGUI()
        {
            SanVeroWorldRoot world = FindFirstObjectByType<SanVeroWorldRoot>();
            if (world == null || !world.GameStarted || Time.timeScale <= 0f || Time.time >= noticeUntil) return;
            GUIStyle style = new GUIStyle(GUI.skin.label)
            {
                fontSize = 18,
                fontStyle = FontStyle.Bold,
                alignment = TextAnchor.MiddleCenter,
                normal = { textColor = Color.white }
            };
            GUI.color = new Color(0.02f, 0.05f, 0.07f, 0.88f);
            GUI.DrawTexture(new Rect(Screen.width * 0.28f, Screen.height * 0.78f, Screen.width * 0.44f, 42f), Texture2D.whiteTexture);
            GUI.color = Color.white;
            GUI.Label(new Rect(Screen.width * 0.28f, Screen.height * 0.78f, Screen.width * 0.44f, 42f), notice, style);
        }
    }
}