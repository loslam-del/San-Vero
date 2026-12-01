using UnityEngine;

namespace SanVero
{
    public static class BuildingArchitect
    {
        public static Material CreateMaterial(Color color)
        {
            var shader = Shader.Find("Standard");
            if (shader == null) shader = Shader.Find("Universal Render Pipeline/Lit");
            var material = new Material(shader) { color = color };
            return material;
        }

        public static GameObject Create(Transform parent, string name, Vector3 position, Vector3 size, Color wallColor, int seed)
        {
            var root = new GameObject(name);
            root.transform.SetParent(parent, false);
            root.transform.localPosition = position;

            Color glass = new Color(0.11f, 0.24f, 0.31f);
            Color trim = Color.Lerp(wallColor, Color.white, 0.32f);
            Color dark = new Color(0.16f, 0.19f, 0.21f);

            var body = new PartMesh("Facade", root.transform, CreateMaterial(wallColor));
            var windows = new PartMesh("Glazing", root.transform, CreateMaterial(glass));
            var details = new PartMesh("Architectural Details", root.transform, CreateMaterial(trim));
            var accents = new PartMesh("Ground Floor", root.transform, CreateMaterial(dark));

            float w = size.x, h = size.y, d = size.z;
            body.Box(new Vector3(0, h * 0.5f, 0), new Vector3(w, h, d));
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
                    AddWindow(windows, details, x, y, windowWidth, windowHeight, d * 0.5f + 0.035f);
                    AddWindow(windows, details, x, y, windowWidth, windowHeight, -d * 0.5f - 0.035f);
                }
                AddSideWindows(windows, details, w, d, y, windowWidth, windowHeight, columns);
                if (floor == 0)
                {
                    accents.Box(new Vector3(0, 1.15f, d * 0.5f + 0.08f), new Vector3(w * 0.58f, 2.1f, 0.18f));
                    details.Box(new Vector3(0, 2.35f, d * 0.5f + 0.14f), new Vector3(w * 0.66f, 0.22f, 0.22f));
                }
            }

            int pilasters = Mathf.Max(3, columns + 1);
            for (int i = 0; i < pilasters; i++)
            {
                float x = -w * 0.5f + i * w / (pilasters - 1);
                details.Box(new Vector3(x, h * 0.5f, d * 0.5f + 0.16f), new Vector3(0.18f, h - 0.8f, 0.28f));
            }

            // Roofline variation gives each building a distinct silhouette.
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
            {
                details.Box(new Vector3(0, h + 0.7f, 0), new Vector3(w * 0.9f, 0.55f, d * 0.9f));
            }

            body.Apply(); windows.Apply(); details.Apply(); accents.Apply();
            return root;
        }

        private static void AddWindow(PartMesh glass, PartMesh trim, float x, float y, float width, float height, float z)
        {
            glass.Box(new Vector3(x, y, z), new Vector3(width, height, 0.09f));
            trim.Box(new Vector3(x, y - height * 0.5f - 0.07f, z), new Vector3(width + 0.18f, 0.12f, 0.16f));
            trim.Box(new Vector3(x, y, z), new Vector3(0.09f, height + 0.12f, 0.16f));
        }

        private static void AddSideWindows(PartMesh glass, PartMesh trim, float width, float depth, float y, float windowWidth, float windowHeight, int columns)
        {
            int sideColumns = Mathf.Max(2, Mathf.FloorToInt(depth / 3.2f));
            for (int side = -1; side <= 1; side += 2)
            for (int i = 0; i < sideColumns; i++)
            {
                float z = -depth * 0.5f + (i + 0.5f) * depth / sideColumns;
                float x = side * (width * 0.5f + 0.035f);
                glass.Box(new Vector3(x, y, z), new Vector3(0.09f, windowHeight, windowWidth));
                trim.Box(new Vector3(x, y - windowHeight * 0.5f - 0.07f, z), new Vector3(0.16f, 0.12f, windowWidth + 0.18f));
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

            public void Apply()
            {
                mesh.SetVertices(vertices);
                mesh.SetTriangles(triangles, 0);
                mesh.RecalculateNormals();
                mesh.RecalculateBounds();
                target.AddComponent<MeshFilter>().sharedMesh = mesh;
                target.AddComponent<MeshRenderer>().sharedMaterial = material;
                if (target.name == "Facade")
                    target.AddComponent<MeshCollider>().sharedMesh = mesh;
            }
        }
    }
}
