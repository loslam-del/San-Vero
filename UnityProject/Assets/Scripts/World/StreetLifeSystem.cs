using UnityEngine;

namespace SanVero
{
    /// <summary>Lightweight ambient pedestrians and friendly city pets for the playable city slice.</summary>
    public sealed class StreetLifeSystem : MonoBehaviour
    {
        private static readonly Vector3[] CitizenSpawns =
        {
            new Vector3(-18f, 0.08f, 25f), new Vector3(18f, 0.08f, 25f),
            new Vector3(-70f, 0.08f, -18f), new Vector3(70f, 0.08f, -18f),
            new Vector3(-125f, 0.08f, -70f), new Vector3(-135f, 0.08f, -120f),
            new Vector3(55f, 0.08f, 80f), new Vector3(80f, 0.08f, 78f),
            new Vector3(125f, 0.08f, -70f), new Vector3(130f, 0.08f, -100f),
            new Vector3(-35f, 0.08f, -95f), new Vector3(35f, 0.08f, -95f),
            new Vector3(0f, 0.08f, 40f), new Vector3(-95f, 0.08f, 45f),
            new Vector3(95f, 0.08f, 30f), new Vector3(20f, 0.08f, -55f)
        };

        public void Build(Transform parent)
        {
            Color[] shirts =
            {
                new Color(0.82f, 0.28f, 0.2f), new Color(0.16f, 0.42f, 0.68f),
                new Color(0.88f, 0.67f, 0.2f), new Color(0.22f, 0.53f, 0.38f),
                new Color(0.55f, 0.32f, 0.65f), new Color(0.82f, 0.82f, 0.76f)
            };
            Color[] trousers =
            {
                new Color(0.16f, 0.2f, 0.28f), new Color(0.34f, 0.29f, 0.23f),
                new Color(0.24f, 0.31f, 0.34f)
            };

            for (int i = 0; i < CitizenSpawns.Length; i++)
            {
                GameObject citizen = new GameObject("Citizen — " + (i + 1).ToString("00"));
                citizen.transform.SetParent(parent, true);
                citizen.transform.position = CitizenSpawns[i];
                StreetCitizen actor = citizen.AddComponent<StreetCitizen>();
                actor.Initialize("Resident " + (i + 1), shirts[i % shirts.Length], trousers[i % trousers.Length],
                    CitizenSpawns[i], 3.2f + (i % 4) * 0.35f, i);
            }

            CreatePet(parent, "Park Dog", new Vector3(-145f, 0.1f, -91f), new Color(0.63f, 0.38f, 0.2f), false);
            CreatePet(parent, "Park Cat", new Vector3(-151f, 0.1f, -99f), new Color(0.48f, 0.5f, 0.53f), true);
            CreatePet(parent, "Marina Dog", new Vector3(26f, 0.1f, -115f), new Color(0.83f, 0.75f, 0.58f), false);
            CreatePet(parent, "Old Town Cat", new Vector3(-111f, 0.1f, -45f), new Color(0.83f, 0.48f, 0.27f), true);
        }

        private void CreatePet(Transform parent, string petName, Vector3 position, Color coat, bool cat)
        {
            GameObject pet = new GameObject(petName);
            pet.transform.SetParent(parent, true);
            pet.transform.position = position;
            CityPet actor = pet.AddComponent<CityPet>();
            actor.Initialize(cat ? "Cat" : "Dog", coat, cat);
        }
    }

    public sealed class StreetCitizen : MonoBehaviour
    {
        private static readonly string[] Lines =
        {
            "The fountain has been broken for three weeks. Classic San Vero.",
            "They say the old metro tunnels go much deeper than the maps show.",
            "Best coffee? The little place near the marina. Don't tell everyone.",
            "I saw a delivery truck drive into the wrong side of the bridge again.",
            "The weather changes faster than the prices around here.",
            "If you need a quiet walk, try the park before sunset.",
            "My neighbour swears the old mine story is true. I think he watches too many films."
        };

        private CharacterController controller;
        private Transform leftArm;
        private Transform rightArm;
        private Transform leftLeg;
        private Transform rightLeg;
        private Transform torso;
        private Vector3 torsoRestPosition;
        private Vector3 home;
        private Vector3 destination;
        private float speed;
        private float phase;
        private float verticalSpeed;
        private float nextDecision;
        private float lineUntil;
        private string displayName;
        private string currentLine = string.Empty;
        private DayNightCycle cityClock;
        private string activity = "Walking around";

        public void Initialize(string residentName, Color shirt, Color trousers, Vector3 origin, float walkSpeed, int seed)
        {
            displayName = residentName;
            cityClock = FindFirstObjectByType<DayNightCycle>();
            home = origin;
            speed = walkSpeed;
            phase = seed * 1.71f;
            controller = gameObject.AddComponent<CharacterController>();
            controller.height = 1.82f;
            controller.radius = 0.29f;
            controller.center = new Vector3(0f, 0.91f, 0f);
            controller.stepOffset = 0.25f;

            Color skin = new Color(0.72f, 0.51f, 0.38f);
            Color hair = seed % 2 == 0 ? new Color(0.16f, 0.12f, 0.1f) : new Color(0.34f, 0.22f, 0.14f);
            torso = Part("Torso", PrimitiveType.Capsule, new Vector3(0f, 1.12f, 0f),
                new Vector3(0.55f, 0.48f, 0.32f), shirt).transform;
            torsoRestPosition = torso.localPosition;
            Part("Head", PrimitiveType.Sphere, new Vector3(0f, 1.83f, 0f), new Vector3(0.39f, 0.43f, 0.37f), skin);
            Part("Hair", PrimitiveType.Sphere, new Vector3(0f, 2.02f, -0.035f), new Vector3(0.4f, 0.2f, 0.38f), hair);
            leftLeg = Part("Left Leg", PrimitiveType.Capsule, new Vector3(-0.15f, 0.48f, 0f),
                new Vector3(0.19f, 0.48f, 0.2f), trousers).transform;
            rightLeg = Part("Right Leg", PrimitiveType.Capsule, new Vector3(0.15f, 0.48f, 0f),
                new Vector3(0.19f, 0.48f, 0.2f), trousers).transform;
            leftArm = Part("Left Arm", PrimitiveType.Capsule, new Vector3(-0.36f, 1.13f, 0f), new Vector3(0.15f, 0.39f, 0.15f), skin).transform;
            rightArm = Part("Right Arm", PrimitiveType.Capsule, new Vector3(0.36f, 1.13f, 0f), new Vector3(0.15f, 0.39f, 0.15f), skin).transform;
            Part("Shoes", PrimitiveType.Cube, new Vector3(-0.15f, 0.1f, 0.08f), new Vector3(0.24f, 0.16f, 0.38f), new Color(0.12f, 0.13f, 0.15f));
            Part("Shoes", PrimitiveType.Cube, new Vector3(0.15f, 0.1f, 0.08f), new Vector3(0.24f, 0.16f, 0.38f), new Color(0.12f, 0.13f, 0.15f));
            ChooseDestination();
        }

        private GameObject Part(string partName, PrimitiveType shape, Vector3 localPosition, Vector3 scale, Color color)
        {
            GameObject part = GameObject.CreatePrimitive(shape);
            part.name = partName;
            part.transform.SetParent(transform, false);
            part.transform.localPosition = localPosition;
            part.transform.localScale = scale;
            Collider collider = part.GetComponent<Collider>();
            if (collider != null) Destroy(collider);
            part.GetComponent<Renderer>().sharedMaterial = BuildingArchitect.CreateMaterial(color);
            return part;
        }

        private void Start()
        {
            if (cityClock == null) cityClock = FindFirstObjectByType<DayNightCycle>();
            ChooseDestination();
        }

        private void Update()
        {
            if (controller == null) return;
            Vector3 offset = destination - transform.position;
            offset.y = 0f;
            if (offset.magnitude < 0.65f || Time.time >= nextDecision) ChooseDestination();

            Vector3 direction = destination - transform.position;
            direction.y = 0f;
            if (direction.sqrMagnitude > 0.05f)
            {
                direction.Normalize();
                Quaternion targetRotation = Quaternion.LookRotation(direction, Vector3.up);
                transform.rotation = Quaternion.Slerp(transform.rotation, targetRotation, Time.deltaTime * 5f);
            }

            if (controller.isGrounded && verticalSpeed < 0f) verticalSpeed = -1.5f;
            verticalSpeed += Physics.gravity.y * Time.deltaTime;
            float moving = direction.sqrMagnitude > 0.05f ? 1f : 0f;
            controller.Move((direction * speed * moving + Vector3.up * verticalSpeed) * Time.deltaTime);
            float gait = Mathf.Sin(Time.time * 7f + phase) * moving;
            float armSwing = gait * 24f;
            float legSwing = gait * 28f;
            if (leftArm != null) leftArm.localRotation = Quaternion.Euler(armSwing, 0f, 0f);
            if (rightArm != null) rightArm.localRotation = Quaternion.Euler(-armSwing, 0f, 0f);
            if (leftLeg != null) leftLeg.localRotation = Quaternion.Euler(-legSwing, 0f, 0f);
            if (rightLeg != null) rightLeg.localRotation = Quaternion.Euler(legSwing, 0f, 0f);
            if (torso != null)
                torso.localPosition = torsoRestPosition + Vector3.up * (Mathf.Abs(gait) * 0.035f);
        }

        private void ChooseDestination()
        {
            float hour = cityClock != null ? cityClock.CurrentHour : 12f;
            Vector3 routineAnchor;
            float radius;
            if (hour >= 7f && hour < 17f)
            {
                activity = "Working nearby";
                routineAnchor = home + new Vector3(5.5f, 0f, 3.8f);
                radius = 5.2f;
            }
            else if (hour >= 17f && hour < 22f)
            {
                activity = "Taking a break";
                routineAnchor = home + new Vector3(-5f, 0f, 4f);
                radius = 4.4f;
            }
            else
            {
                activity = "Heading home";
                routineAnchor = home;
                radius = 1.2f;
            }

            Vector2 circle = Random.insideUnitCircle * radius;
            destination = routineAnchor + new Vector3(circle.x, 0f, circle.y);
            nextDecision = Time.time + Random.Range(4f, 9f);
        }

        public void Interact()
        {
            currentLine = Lines[Random.Range(0, Lines.Length)];
            lineUntil = Time.time + 5.5f;
            SkillProgression skills = FindFirstObjectByType<SkillProgression>();
            if (skills != null) skills.AddExperience(SkillKind.Observation, 4);
        }

        private void OnGUI()
        {
            if (Time.time > lineUntil || Camera.main == null) return;
            Vector3 screen = Camera.main.WorldToScreenPoint(transform.position + Vector3.up * 2.35f);
            if (screen.z <= 0f) return;
            GUI.Label(new Rect(screen.x - 180f, Screen.height - screen.y - 20f, 360f, 42f),
                displayName + " • " + activity + ": " + currentLine);
        }
    }

    public sealed class CityPet : MonoBehaviour
    {
        private Vector3 home;
        private Vector3 target;
        private float nextMove;
        private float nextLine;
        private string petType;
        private bool isCat;

        public void Initialize(string type, Color coat, bool cat)
        {
            petType = type;
            isCat = cat;
            home = transform.position;
            GameObject body = Part("Body", PrimitiveType.Capsule, new Vector3(0f, 0.38f, 0f),
                new Vector3(0.34f, 0.27f, 0.28f), coat);
            body.transform.localRotation = Quaternion.Euler(0f, 0f, 90f);
            Part("Head", PrimitiveType.Sphere, new Vector3(0f, 0.58f, 0.27f), new Vector3(0.29f, 0.27f, 0.27f), coat);
            Part("Tail", PrimitiveType.Capsule, new Vector3(0f, 0.55f, -0.32f),
                new Vector3(0.09f, 0.25f, 0.09f), coat).transform.localRotation = Quaternion.Euler(25f, 0f, 0f);
            Part("Ear L", PrimitiveType.Cube, new Vector3(-0.16f, 0.82f, 0.28f), new Vector3(0.1f, 0.22f, 0.1f), coat).transform.localRotation = Quaternion.Euler(0f, 0f, -18f);
            Part("Ear R", PrimitiveType.Cube, new Vector3(0.16f, 0.82f, 0.28f), new Vector3(0.1f, 0.22f, 0.1f), coat).transform.localRotation = Quaternion.Euler(0f, 0f, 18f);
            for (int i = 0; i < 4; i++)
                Part("Leg", PrimitiveType.Capsule, new Vector3(i % 2 == 0 ? -0.18f : 0.18f, 0.17f, i < 2 ? -0.16f : 0.18f),
                    new Vector3(0.09f, 0.2f, 0.09f), coat);
            var hitbox = gameObject.AddComponent<SphereCollider>();
            hitbox.center = new Vector3(0f, 0.4f, 0f);
            hitbox.radius = 0.62f;
            ChooseTarget();
        }

        private GameObject Part(string partName, PrimitiveType shape, Vector3 localPosition, Vector3 scale, Color color)
        {
            GameObject part = GameObject.CreatePrimitive(shape);
            part.name = partName;
            part.transform.SetParent(transform, false);
            part.transform.localPosition = localPosition;
            part.transform.localScale = scale;
            Collider collider = part.GetComponent<Collider>();
            if (collider != null) Destroy(collider);
            part.GetComponent<Renderer>().sharedMaterial = BuildingArchitect.CreateMaterial(color);
            return part;
        }

        private void Update()
        {
            if (Time.time >= nextMove) ChooseTarget();
            Vector3 delta = target - transform.position;
            delta.y = 0f;
            if (delta.sqrMagnitude < 0.16f) return;
            Vector3 direction = delta.normalized;
            transform.rotation = Quaternion.Slerp(transform.rotation, Quaternion.LookRotation(direction), Time.deltaTime * 3f);
            transform.position += direction * (isCat ? 0.75f : 1.2f) * Time.deltaTime;
        }

        private void ChooseTarget()
        {
            Vector2 wander = Random.insideUnitCircle * 2.2f;
            target = home + new Vector3(wander.x, 0f, wander.y);
            nextMove = Time.time + Random.Range(3f, 7f);
        }

        public void Interact()
        {
            nextLine = Time.time + 3f;
            currentMessage = isCat ? "The cat purrs and rubs against your leg." : "The dog wags its tail happily.";
        }

        private string currentMessage = string.Empty;

        private void OnGUI()
        {
            if (Time.time > nextLine || Camera.main == null) return;
            Vector3 screen = Camera.main.WorldToScreenPoint(transform.position + Vector3.up * 1.25f);
            if (screen.z > 0f)
                GUI.Label(new Rect(screen.x - 140f, Screen.height - screen.y - 18f, 280f, 32f), petType + ": " + currentMessage);
        }
    }
}