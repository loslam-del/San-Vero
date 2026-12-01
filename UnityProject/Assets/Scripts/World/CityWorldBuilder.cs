using UnityEngine;

namespace SanVero
{
    public sealed class CityWorldBuilder : MonoBehaviour
    {
        private static readonly Color Asphalt = new Color(0.12f, 0.15f, 0.18f);
        private static readonly Color Sidewalk = new Color(0.55f, 0.55f, 0.51f);
        private static readonly Color PlazaStone = new Color(0.72f, 0.68f, 0.59f);

        public void Build()
        {
            CreateBox("Peninsula Ground", new Vector3(0f, -0.65f, 0f), new Vector3(360f, 1f, 300f), new Color(0.28f, 0.39f, 0.31f));
            CreateBox("Surrounding Sea", new Vector3(0f, -1.35f, 0f), new Vector3(1400f, 0.2f, 1400f), new Color(0.08f, 0.35f, 0.48f));
            CreateBox("Central Avenue", new Vector3(0f, -0.08f, 0f), new Vector3(15f, 0.18f, 260f), Asphalt);
            CreateBox("Cross Avenue", new Vector3(0f, -0.07f, 0f), new Vector3(330f, 0.18f, 14f), Asphalt);

            BuildPlaza();
            BuildDistrictBlocks();
            BuildBridgeApproach();
        }

        private void BuildPlaza()
        {
            var plaza = CreateBox("San Vero Grand Plaza", new Vector3(0f, 0.02f, -8f), new Vector3(48f, 0.28f, 42f), PlazaStone);
            plaza.transform.SetParent(transform, true);

            CreateBox("Fountain Basin", new Vector3(0f, 0.42f, -8f), new Vector3(9f, 0.55f, 9f), new Color(0.56f, 0.62f, 0.62f));
            CreateBox("Fountain Water", new Vector3(0f, 0.73f, -8f), new Vector3(7.7f, 0.08f, 7.7f), new Color(0.12f, 0.62f, 0.76f));
            CreateBox("Fountain Core", new Vector3(0f, 1.25f, -8f), new Vector3(1.1f, 1.0f, 1.1f), new Color(0.84f, 0.78f, 0.64f));
            for (int i = 0; i < 8; i++)
            {
                float angle = i * Mathf.PI / 4f;
                Vector3 p = new Vector3(Mathf.Cos(angle) * 13f, 0.42f, -8f + Mathf.Sin(angle) * 13f);
                CreateBox("Plaza Bollard", p, new Vector3(0.42f, 0.9f, 0.42f), new Color(0.27f, 0.31f, 0.34f));
            }
        }

        private void BuildDistrictBlocks()
        {
            for (int road = -2; road <= 2; road++)
            {
                float x = road * 57f;
                float z = road * 53f;
                CreateBox("North-South Street", new Vector3(x, -0.02f, 0f), new Vector3(12f, 0.16f, 260f), Asphalt);
                CreateBox("East-West Street", new Vector3(0f, -0.02f, z), new Vector3(330f, 0.16f, 12f), Asphalt);
                CreateBox("Street Sidewalk West", new Vector3(x - 7.2f, 0.02f, 0f), new Vector3(2.2f, 0.22f, 260f), Sidewalk);
                CreateBox("Street Sidewalk East", new Vector3(x + 7.2f, 0.02f, 0f), new Vector3(2.2f, 0.22f, 260f), Sidewalk);
                CreateBox("Street Sidewalk North", new Vector3(0f, 0.02f, z + 7.2f), new Vector3(330f, 0.22f, 2.2f), Sidewalk);
                CreateBox("Street Sidewalk South", new Vector3(0f, 0.02f, z - 7.2f), new Vector3(330f, 0.22f, 2.2f), Sidewalk);
            }
            Color[] palettes =
            {
                new Color(0.79f, 0.72f, 0.62f), new Color(0.62f, 0.72f, 0.75f),
                new Color(0.79f, 0.76f, 0.68f), new Color(0.67f, 0.68f, 0.61f),
                new Color(0.73f, 0.62f, 0.55f), new Color(0.57f, 0.66f, 0.69f)
            };

            int buildingId = 0;
            for (int x = -2; x <= 2; x++)
            for (int z = -2; z <= 2; z++)
            {
                if (x == 0 && z == 0) continue;
                float centerX = x * 57f;
                float centerZ = z * 53f;
                for (int local = 0; local < 4; local++)
                {
                    float offsetX = (local % 2 == 0 ? -13f : 13f);
                    float offsetZ = (local < 2 ? -12f : 12f);
                    float width = 17f + ((buildingId * 7) % 6);
                    float depth = 16f + ((buildingId * 11) % 5);
                    float height = 13f + ((buildingId * 13) % 30);
                    if (Mathf.Abs(x) == 2) height += 9f;
                    Vector3 position = new Vector3(centerX + offsetX, 0f, centerZ + offsetZ);
                    BuildingArchitect.Create(transform, "Building " + (++buildingId), position,
                        new Vector3(width, height, depth), palettes[buildingId % palettes.Length], buildingId);
                }
            }
        }

        private void BuildBridgeApproach()
        {
            CreateBox("Closed Mainland Bridge", new Vector3(0f, 0.35f, 142f), new Vector3(17f, 0.8f, 110f), new Color(0.34f, 0.37f, 0.39f));
            for (int side = -1; side <= 1; side += 2)
            {
                CreateBox("Bridge Rail", new Vector3(side * 8.1f, 1.35f, 142f), new Vector3(0.35f, 1.6f, 110f), new Color(0.18f, 0.22f, 0.25f));
            }
            CreateBox("Restricted Gate", new Vector3(0f, 2.2f, 92f), new Vector3(13f, 4.2f, 1.2f), new Color(0.48f, 0.22f, 0.17f));
        }

        private GameObject CreateBox(string name, Vector3 position, Vector3 scale, Color color)
        {
            var go = GameObject.CreatePrimitive(PrimitiveType.Cube);
            go.name = name;
            go.transform.SetParent(transform, false);
            go.transform.localPosition = position;
            go.transform.localScale = scale;
            var renderer = go.GetComponent<Renderer>();
            renderer.sharedMaterial = BuildingArchitect.CreateMaterial(color);
            return go;
        }
    }
}
