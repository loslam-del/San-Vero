using System.Collections.Generic;
using UnityEngine;

namespace SanVero
{
    public static class BuildingArchitect
    {
        private static readonly Dictionary<Color, Material> MaterialCache = new Dictionary<Color, Material>();

        public static Material CreateMaterial(Color color)
        {
            if (MaterialCache.TryGetValue(color, out Material cached) && cached != null) return cached;
            Shader shader = Shader.Find("Universal Render Pipeline/Lit");
            if (shader == null) shader = Shader.Find("Standard");
            if (shader == null) shader = Shader.Find("Hidden/InternalErrorShader");
            var material = new Material(shader) { color = color };
            MaterialCache[color] = material;
            return material;
        }

        public static GameObject Create(Transform parent, string name, Vector3 position, Vector3 size, Color wallColor, int seed)
        {
            var root = new GameObject(name);
            root.transform.SetParent(parent, false);
            root.transform.localPosition = position;

            Color glass = new Color(0.10f, 0.24f, 0.31f);
            Color trim = Color.Lerp(wallColor, Color.white, 0.32f);
            Color dark = new Color(0.16f, 0.19f, 0.21f);
            Color interior = Color.Lerp(wallColor, new Color(0.78f, 0.76f, 0.68f), 0.52f);

            var body = new PartMesh("Facade", root.transform, CreateMaterial(wallColor));
            var windows = new PartMesh("Glazing", root.transform, CreateMaterial(glass));
            var details = new PartMesh("Architectural Details", root.transform, CreateMaterial(trim));
            var inside = new PartMesh("Interior Surfaces", root.transform, CreateMaterial(interior));

            float w = size.x, h = size.y, d = size.z;
            float wall = 0.42f;
            float doorWidth = Mathf.Min(2.2f, w * 0.24f);
            float doorHeight = 2.45f;

            // Hollow shell with a genuine entrance gap.
            body.Box(new Vector3(0, 0.16f, 0), new Vector3(w, 0.32f, d));
            body.Box(new Vector3(0, h - 0.18f, 0), new Vector3(w, 0.36f, d));
            body.Box(new Vector3(-w * 0.5f + wall * 0.5f, h * 0.5f, 0), new Vector3(wall, h, d));
            body.Box(new Vector3(w * 0.5f - wall * 0.5f, h * 0.5f, 0), new Vector3(wall, h, d));
            body.Box(new Vector3(-w * 0.25f - doorWidth * 0.25f, h * 0.5f, d * 0.5f - wall * 0.5f),
                new Vector3((w - doorWidth) * 0.5f, h, wall));
            body.Box(new Vector3(w * 0.25f + doorWidth * 0.25f, h * 0.5f, d * 0.5f - wall * 0.5f),
                new Vector3((w - doorWidth) * 0.5f, h, wall));
            body.Box(new Vector3(0, doorHeight + (h - doorHeight) * 0.5f, d * 0.5f - wall * 0.5f),
                new Vector3(doorWidth, h - doorHeight, wall));
            body.Box(new Vector3(0, h * 0.5f, -d * 0.5f + wall * 0.5f), new Vector3(w, h, wall));

            // Basic visible interior depth and different room-divider layouts.
            inside.Box(new Vector3(0, 0.34f, 0), new Vector3(w - 0.9f, 0.12f, d - 0.9f));
            inside.Box(new Vector3(0, h - 0.42f, 0), new Vector3(w - 0.9f, 0.12f, d - 0.9f));
            if (seed % 2 == 0)
                inside.Box(new Vector3(w * 0.22f, 1.65f, -d * 0.12f), new Vector3(0.16f, 2.5f, d * 0.58f));
            else
                inside.Box(new Vector3(-w * 0.18f, 1.65f, -d * 0.12f), new Vector3(w * 0.48f, 2.5f, 0.16f));

            details.Box(new Vector3(0, h + 0.22f, 0), new Vector3(w + 0.7f, 0.45f, d + 0.7f));
            details.Box(new Vector3(0, 0.35f, 0), new Vector3(w + 0.35f, 0.55f, d + 0.35f));

            int floors = Mathf.Max(2, Mathf.FloorToInt(h / 3.25f));
            int columns = Mathf.Max(2, Mathf.FloorToInt(w / 3.2f));
            float floorStep = (h - 2.2f) / floors;
            float windowWidth = Mathf.Min(1.65f, (w - 2f) / columns * 0.62f);
            float windowHeight = Mathf.Min(1.9f, floorStep * 0.62f);

            for (int floor = 0; floor < floors; floor++)
            {
                float y = 1.65f + floor * floorStep + floorStep * 0.5f;
                for (int column = 0; column < columns; column++)
                {
                    float x = -w * 0.5f + (column + 0.5f) * w / columns;
                    if (!(floor == 0 && Mathf.Abs(x) < doorWidth * 0.65f))
                    {
                        AddWindow(windows, details, x, y, windowWidth, windowHeight, d * 0.5f + 0.035f,
                            (seed + floor * 3 + column) % 4 == 0 && floor > 0);
                        AddWindow(windows, details, x, y, windowWidth, windowHeight, -d * 0.5f - 0.035f, false);
                    }
                }
                AddSideWindows(windows, details, w, d, y, windowWidth, windowHeight);
            }

            int pilasters = Mathf.Max(3, columns + 1);
            for (int i = 0; i < pilasters; i++)
            {
                float x = -w * 0.5f + i * w / (pilasters - 1);
                details.Box(new Vector3(x, h * 0.5f, d * 0.5f + 0.16f), new Vector3(0.18f, h - 0.8f, 0.28f));
            }

            var hinge = new GameObject("Entrance Door Hinge");
            hinge.transform.SetParent(root.transform, false);
            hinge.transform.localPosition = new Vector3(-doorWidth * 0.5f, 0.34f, d * 0.5f + 0.06f);
            var leaf = GameObject.CreatePrimitive(PrimitiveType.Cube);
            leaf.name = "Door";
            leaf.transform.SetParent(hinge.transform, false);
            leaf.transform.localPosition = new Vector3(doorWidth * 0.5f, doorHeight * 0.5f, 0f);
            leaf.transform.localScale = new Vector3(doorWidth, doorHeight, 0.16f);
            leaf.GetComponent<Renderer>().sharedMaterial = CreateMaterial(Color.Lerp(dark, wallColor, 0.35f));
            hinge.AddComponent<DoorInteractable>();

            if (seed % 3 == 0)
            {
                details.Box(new Vector3(0, h + 1.0f, 0), new Vector3(w * 0.42f, 1.1f, d * 0.42f));
                details.Box(new Vector3(0, h + 1.65f, 0), new Vector3(0.45f, 0.5f, 0.45f));
            }
            else if (seed % 3 == 1)
            {
                details.Box(new Vector3(0, h + 0.85f, 0), new Vector3(w * 0.72f, 0.75f, d * 0.72f));
                details.Box(new Vector3(w * 0.28f, h + 1.45f, 0), new Vector3(0.5f, 0.7f, 0.5f));
            }
            else
                details.Box(new Vector3(0, h + 0.7f, 0), new Vector3(w * 0.9f, 0.55f, d * 0.9f));

            body.Apply(true);
            windows.Apply(false);
            details.Apply(false);
            inside.Apply(false);
            return root;
        }

        private static void AddWindow(PartMesh glass, PartMesh trim, float x, float y, float width, float height, float z, bool balcony)
        {
            // Recessed glazing with a complete four-sided frame and a central mullion.
            glass.Box(new Vector3(x, y, z), new Vector3(width, height, 0.09f));
            float frame = 0.11f;
            float frameDepth = 0.18f;
            trim.Box(new Vector3(x, y - height * 0.5f - frame * 0.5f, z), new Vector3(width + frame * 2f, frame, frameDepth));
            trim.Box(new Vector3(x, y + height * 0.5f + frame * 0.5f, z), new Vector3(width + frame * 2f, frame, frameDepth));
            trim.Box(new Vector3(x - width * 0.5f - frame * 0.5f, y, z), new Vector3(frame, height + frame * 2f, frameDepth));
            trim.Box(new Vector3(x + width * 0.5f + frame * 0.5f, y, z), new Vector3(frame, height + frame * 2f, frameDepth));
            trim.Box(new Vector3(x, y, z - 0.012f), new Vector3(0.055f, height, 0.11f));

            if (!balcony) return;

            // Small projecting balcony: slab, front rail and two returns.
            float projection = 0.72f;
            float front = z + (z > 0f ? 1f : -1f) * projection;
            float railHeight = 0.72f;
            trim.Box(new Vector3(x, y - height * 0.5f - 0.22f, z + (z > 0f ? 1f : -1f) * projection * 0.5f),
                new Vector3(width + 0.7f, 0.16f, projection + 0.18f));
            trim.Box(new Vector3(x, y - height * 0.5f + railHeight * 0.35f, front),
                new Vector3(width + 0.62f, 0.09f, 0.09f));
            trim.Box(new Vector3(x - width * 0.5f - 0.25f, y - height * 0.5f + railHeight * 0.35f, z),
                new Vector3(0.09f, 0.09f, projection));
            trim.Box(new Vector3(x + width * 0.5f + 0.25f, y - height * 0.5f + railHeight * 0.35f, z),
                new Vector3(0.09f, 0.09f, projection));
            trim.Box(new Vector3(x, y - height * 0.5f + railHeight * 0.5f, front),
                new Vector3(0.07f, railHeight, 0.07f));
        }

        private static void AddSideWindows(PartMesh glass, PartMesh trim, float width, float depth, float y, float windowWidth, float windowHeight)
        {
            int sideColumns = Mathf.Max(2, Mathf.FloorToInt(depth / 3.2f));
            for (int side = -1; side <= 1; side += 2)
            for (int i = 0; i < sideColumns; i++)
            {
                float z = -depth * 0.5f + (i + 0.5f) * depth / sideColumns;
                float x = side * (width * 0.5f + 0.035f);
                glass.Box(new Vector3(x, y, z), new Vector3(0.09f, windowHeight, windowWidth));
                float frame = 0.11f;
                trim.Box(new Vector3(x, y - windowHeight * 0.5f - frame * 0.5f, z),
                    new Vector3(0.18f, frame, windowWidth + frame * 2f));
                trim.Box(new Vector3(x, y + windowHeight * 0.5f + frame * 0.5f, z),
                    new Vector3(0.18f, frame, windowWidth + frame * 2f));
                trim.Box(new Vector3(x, y, z - windowWidth * 0.5f - frame * 0.5f),
                    new Vector3(0.18f, windowHeight + frame * 2f, frame));
                trim.Box(new Vector3(x, y, z + windowWidth * 0.5f + frame * 0.5f),
                    new Vector3(0.18f, windowHeight + frame * 2f, frame));
                trim.Box(new Vector3(x, y, z), new Vector3(0.19f, windowHeight, 0.055f));
            }
        }

        private sealed class PartMesh
        {
            private readonly GameObject target;
            private readonly Mesh mesh = new Mesh();
            private readonly Material material;
            private readonly System.Collections.Generic.List<Vector3> vertices = new System.Collections.Generic.List<Vector3>();
            private readonly System.Collections.Generic.List<int> triangles = new System.Collections.Generic.List<int>();

            public PartMesh(string name, Transform parent, Material material)
            {
                target = new GameObject(name);
                target.transform.SetParent(parent, false);
                this.material = material;
            }

            public void Box(Vector3 center, Vector3 size)
            {
                int start = vertices.Count;
                Vector3 e = size * 0.5f;
                Vector3[] v =
                {
                    center + new Vector3(-e.x,-e.y,-e.z), center + new Vector3(e.x,-e.y,-e.z),
                    center + new Vector3(e.x,e.y,-e.z), center + new Vector3(-e.x,e.y,-e.z),
                    center + new Vector3(-e.x,-e.y,e.z), center + new Vector3(e.x,-e.y,e.z),
                    center + new Vector3(e.x,e.y,e.z), center + new Vector3(-e.x,e.y,e.z)
                };
                vertices.AddRange(v);
                int[] t = { 0,2,1, 0,3,2, 4,5,6, 4,6,7, 0,1,5, 0,5,4,
                            2,3,7, 2,7,6, 1,2,6, 1,6,5, 3,0,4, 3,4,7 };
                for (int i = 0; i < t.Length; i++) triangles.Add(start + t[i]);
            }

            public void Apply(bool addCollider)
            {
                mesh.SetVertices(vertices);
                mesh.SetTriangles(triangles, 0);
                mesh.RecalculateNormals();
                mesh.RecalculateBounds();
                target.AddComponent<MeshFilter>().sharedMesh = mesh;
                target.AddComponent<MeshRenderer>().sharedMaterial = material;
                if (addCollider) target.AddComponent<MeshCollider>().sharedMesh = mesh;
            }
        }
    }
}