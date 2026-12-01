using System.Collections.Generic;
using UnityEngine;

namespace SanVero
{
    /// <summary>
    /// Lightweight ambient traffic for the first playable city districts.
    /// Cars follow closed road loops, keep lane spacing and slow down behind one another.
    /// </summary>
    public sealed class TrafficSystem : MonoBehaviour
    {
        private readonly List<AmbientTrafficCar> cars = new List<AmbientTrafficCar>();

        public int ActiveVehicleCount => cars.Count;

        public void Build(Transform parent)
        {
            BuildLoop(parent, "Central District Traffic", new[]
            {
                new Vector3(-57f, 0f, -55.5f),
                new Vector3(59.5f, 0f, -53f),
                new Vector3(57f, 0f, 55.5f),
                new Vector3(-59.5f, 0f, 53f)
            }, 6, 0);

            BuildLoop(parent, "Outer District Traffic", new[]
            {
                new Vector3(-114f, 0f, -108.5f),
                new Vector3(116.5f, 0f, -106f),
                new Vector3(114f, 0f, 108.5f),
                new Vector3(-116.5f, 0f, 106f)
            }, 8, 1);
        }

        private void BuildLoop(Transform parent, string routeName, Vector3[] points, int count, int paletteOffset)
        {
            float routeLength = 0f;
            for (int i = 0; i < points.Length; i++)
                routeLength += Vector3.Distance(points[i], points[(i + 1) % points.Length]);

            for (int i = 0; i < count; i++)
            {
                GameObject car = new GameObject(routeName + " — " + (i + 1).ToString("00"));
                car.transform.SetParent(parent, false);
                car.transform.position = PointAtDistance(points, routeLength * i / count, out Vector3 direction);
                car.transform.rotation = Quaternion.LookRotation(direction, Vector3.up);

                Color paint = Paint((i + paletteOffset * 3) % 8);
                BuildCarVisual(car.transform, paint, i);
                BoxCollider collider = car.AddComponent<BoxCollider>();
                collider.center = new Vector3(0f, 0.72f, 0f);
                collider.size = new Vector3(2.05f, 1.25f, 4.55f);
                Rigidbody body = car.AddComponent<Rigidbody>();
                body.mass = 1250f;
                body.isKinematic = true;
                body.interpolation = RigidbodyInterpolation.Interpolate;
                body.collisionDetectionMode = CollisionDetectionMode.ContinuousSpeculative;

                AmbientTrafficCar trafficCar = car.AddComponent<AmbientTrafficCar>();
                trafficCar.Initialize(points, routeLength * i / count, 6.2f + (i % 3) * 0.65f);
                cars.Add(trafficCar);
            }
        }

        private static Color Paint(int index)
        {
            switch (index)
            {
                case 0: return new Color(0.78f, 0.18f, 0.14f);
                case 1: return new Color(0.12f, 0.32f, 0.62f);
                case 2: return new Color(0.78f, 0.72f, 0.58f);
                case 3: return new Color(0.16f, 0.48f, 0.36f);
                case 4: return new Color(0.82f, 0.48f, 0.12f);
                case 5: return new Color(0.3f, 0.32f, 0.35f);
                case 6: return new Color(0.72f, 0.72f, 0.68f);
                default: return new Color(0.42f, 0.22f, 0.5f);
            }
        }

        private static void BuildCarVisual(Transform root, Color paint, int seed)
        {
            Part(root, "Body", PrimitiveType.Cube, new Vector3(0f, 0.72f, 0f),
                new Vector3(1.92f, 0.72f, 4.2f), paint);
            Part(root, "Cabin", PrimitiveType.Cube, new Vector3(0f, 1.34f, -0.18f),
                new Vector3(1.55f, 0.72f, 2.15f), Color.Lerp(paint, new Color(0.12f, 0.19f, 0.23f), 0.32f));
            Part(root, "Front Glass", PrimitiveType.Cube, new Vector3(0f, 1.43f, 0.92f),
                new Vector3(1.43f, 0.48f, 0.08f), new Color(0.16f, 0.31f, 0.38f));
            Part(root, "Rear Glass", PrimitiveType.Cube, new Vector3(0f, 1.43f, -1.27f),
                new Vector3(1.43f, 0.48f, 0.08f), new Color(0.16f, 0.31f, 0.38f));
            Part(root, "Front Bumper", PrimitiveType.Cube, new Vector3(0f, 0.48f, 2.13f),
                new Vector3(1.85f, 0.2f, 0.16f), new Color(0.18f, 0.2f, 0.21f));
            Part(root, "Rear Bumper", PrimitiveType.Cube, new Vector3(0f, 0.48f, -2.13f),
                new Vector3(1.85f, 0.2f, 0.16f), new Color(0.18f, 0.2f, 0.21f));

            Color headlight = new Color(1f, 0.88f, 0.62f);
            Color tailLight = new Color(0.72f, 0.06f, 0.04f);
            for (int side = -1; side <= 1; side += 2)
            {
                Part(root, "Headlight", PrimitiveType.Cube, new Vector3(side * 0.68f, 0.82f, 2.12f),
                    new Vector3(0.34f, 0.2f, 0.07f), headlight);
                Part(root, "Tail Light", PrimitiveType.Cube, new Vector3(side * 0.68f, 0.82f, -2.12f),
                    new Vector3(0.34f, 0.2f, 0.07f), tailLight);
                GameObject wheel = Part(root, "Traffic Wheel", PrimitiveType.Cylinder,
                    new Vector3(side * 0.96f, 0.38f, 1.34f), new Vector3(0.32f, 0.16f, 0.32f),
                    new Color(0.07f, 0.08f, 0.09f));
                wheel.transform.localRotation = Quaternion.Euler(0f, 0f, 90f);
                GameObject rearWheel = Part(root, "Traffic Wheel", PrimitiveType.Cylinder,
                    new Vector3(side * 0.96f, 0.38f, -1.34f), new Vector3(0.32f, 0.16f, 0.32f),
                    new Color(0.07f, 0.08f, 0.09f));
                rearWheel.transform.localRotation = Quaternion.Euler(0f, 0f, 90f);
            }
        }

        private static GameObject Part(Transform parent, string partName, PrimitiveType shape,
            Vector3 position, Vector3 scale, Color color)
        {
            GameObject part = GameObject.CreatePrimitive(shape);
            part.name = partName;
            part.transform.SetParent(parent, false);
            part.transform.localPosition = position;
            part.transform.localScale = scale;
            Collider collider = part.GetComponent<Collider>();
            if (collider != null) Object.Destroy(collider);
            part.GetComponent<Renderer>().sharedMaterial = BuildingArchitect.CreateMaterial(color);
            return part;
        }

        private static Vector3 PointAtDistance(Vector3[] points, float distance, out Vector3 direction)
        {
            float remaining = distance;
            for (int i = 0; i < points.Length; i++)
            {
                Vector3 start = points[i];
                Vector3 end = points[(i + 1) % points.Length];
                float length = Vector3.Distance(start, end);
                if (remaining <= length || i == points.Length - 1)
                {
                    direction = (end - start).normalized;
                    return Vector3.Lerp(start, end, length > 0.001f ? Mathf.Clamp01(remaining / length) : 0f);
                }
                remaining -= length;
            }
            direction = Vector3.forward;
            return points[0];
        }
    }

    public sealed class AmbientTrafficCar : MonoBehaviour
    {
        private Vector3[] route;
        private float routeLength;
        private float distanceAlongRoute;
        private float cruiseSpeed;
        private float currentSpeed;
        private Rigidbody body;
        private Transform[] wheels;
        private float wheelSpin;

        public void Initialize(Vector3[] points, float startDistance, float speed)
        {
            route = (Vector3[])points.Clone();
            routeLength = 0f;
            for (int i = 0; i < route.Length; i++)
                routeLength += Vector3.Distance(route[i], route[(i + 1) % route.Length]);
            distanceAlongRoute = Mathf.Repeat(startDistance, routeLength);
            cruiseSpeed = speed;
            currentSpeed = speed;
            body = GetComponent<Rigidbody>();
            wheels = GetComponentsInChildren<Transform>();
        }

        private void FixedUpdate()
        {
            if (body == null || route == null || route.Length < 2 || Time.timeScale <= 0f) return;

            Vector3 current = transform.position;
            Vector3 forward = transform.forward;
            Vector3 castOrigin = current + forward * 2.55f + Vector3.up * 0.7f;
            bool blocked = false;
            if (Physics.SphereCast(castOrigin, 0.55f, forward, out RaycastHit hit, 7.5f,
                Physics.DefaultRaycastLayers, QueryTriggerInteraction.Ignore))
            {
                AmbientTrafficCar other = hit.collider.GetComponentInParent<AmbientTrafficCar>();
                if (other != null && other != this) blocked = true;
            }

            float targetSpeed = blocked ? 0f : cruiseSpeed;
            currentSpeed = Mathf.MoveTowards(currentSpeed, targetSpeed, Time.fixedDeltaTime * (blocked ? 12f : 2.2f));
            distanceAlongRoute = Mathf.Repeat(distanceAlongRoute + currentSpeed * Time.fixedDeltaTime, routeLength);
            Vector3 target = PointAtDistance(distanceAlongRoute, out Vector3 direction);
            Vector3 next = Vector3.MoveTowards(current, target, currentSpeed * Time.fixedDeltaTime);
            next.y = 0f;
            Quaternion rotation = Quaternion.LookRotation(direction, Vector3.up);
            body.MovePosition(next);
            body.MoveRotation(Quaternion.Slerp(body.rotation, rotation, Time.fixedDeltaTime * 4.5f));
        }

        private void Update()
        {
            if (wheels == null || currentSpeed < 0.1f) return;
            wheelSpin += currentSpeed * Time.deltaTime * 95f;
            foreach (Transform wheel in wheels)
            {
                if (wheel != transform && wheel.name == "Traffic Wheel")
                    wheel.localRotation = Quaternion.Euler(0f, 0f, 90f) * Quaternion.Euler(wheelSpin, 0f, 0f);
            }
        }

        private Vector3 PointAtDistance(float distance, out Vector3 direction)
        {
            float remaining = distance;
            for (int i = 0; i < route.Length; i++)
            {
                Vector3 start = route[i];
                Vector3 end = route[(i + 1) % route.Length];
                float length = Vector3.Distance(start, end);
                if (remaining <= length || i == route.Length - 1)
                {
                    direction = (end - start).normalized;
                    return Vector3.Lerp(start, end, length > 0.001f ? Mathf.Clamp01(remaining / length) : 0f);
                }
                remaining -= length;
            }
            direction = Vector3.forward;
            return route[0];
        }
    }
}