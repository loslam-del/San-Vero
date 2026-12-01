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
            Color ocean = new Color(0.055f, 0.29f, 0.43f);
            // Visible ocean surrounds three sides of the land without flooding the playable terrain.
            CreateBox("West Ocean", new Vector3(-360f, -0.10f, 0f), new Vector3(360f, 0.1f, 1400f), ocean);
            CreateBox("East Ocean", new Vector3(360f, -0.10f, 0f), new Vector3(360f, 0.1f, 1400f), ocean);
            CreateBox("South Ocean", new Vector3(0f, -0.10f, -500f), new Vector3(1400f, 0.1f, 700f), ocean);
            CreateBox("North Ocean", new Vector3(0f, -0.10f, 500f), new Vector3(1400f, 0.1f, 700f), ocean);
            CreateBox("Central Avenue", new Vector3(0f, -0.08f, 0f), new Vector3(15f, 0.18f, 260f), Asphalt);
            CreateBox("Cross Avenue", new Vector3(0f, -0.07f, 0f), new Vector3(330f, 0.18f, 14f), Asphalt);

            BuildPlaza();
            BuildDistrictBlocks();
            BuildStreetFurniture();
            BuildCentralPark();
            BuildCanal();
            BuildWaterfront();
            BuildDistrictLandmarks();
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
                    float height = 9f + ((buildingId * 13) % 18);
                    if (Mathf.Abs(x) <= 1 && Mathf.Abs(z) <= 1) height += 15f + ((buildingId * 7) % 15);
                    if (x == -2 && z == -1) height = 7f + ((buildingId * 3) % 7);
                    if (x == 2 && z == 2) height += 5f;
                    Vector3 position = new Vector3(centerX + offsetX, 0f, centerZ + offsetZ);
                    BuildingArchitect.Create(transform, "Building " + (++buildingId), position,
                        new Vector3(width, height, depth), palettes[buildingId % palettes.Length], buildingId);
                }
            }
        }


        private void BuildDistrictLandmarks()
        {
            // Old Town: compact stone square, clock tower and narrow historic frontage.
            CreateBox("Old Town Square", new Vector3(-112f, 0.02f, -54f), new Vector3(36f, 0.3f, 34f), new Color(0.68f, 0.59f, 0.46f));
            CreateBox("Old Town Clock Tower", new Vector3(-112f, 12f, -54f), new Vector3(7f, 24f, 7f), new Color(0.73f, 0.66f, 0.54f));
            CreateBox("Clock Tower Roof", new Vector3(-112f, 25f, -54f), new Vector3(9f, 2f, 9f), new Color(0.28f, 0.24f, 0.2f));
            CreateDistrictSign("OLD TOWN", new Vector3(-112f, 27f, -45f), new Color(0.94f, 0.83f, 0.62f));

            // Industrial district: workshops, loading bays and chimneys.
            for (int i = 0; i < 4; i++)
            {
                float x = 95f + i * 14f;
                CreateBox("Industrial Factory", new Vector3(x, 6f, 54f), new Vector3(12f, 12f, 24f), new Color(0.42f, 0.46f, 0.47f));
                CreateBox("Factory Roof", new Vector3(x, 12.3f, 54f), new Vector3(12.8f, 0.7f, 24.8f), new Color(0.24f, 0.28f, 0.3f));
                CreateBox("Factory Loading Door", new Vector3(x, 2.4f, 41.8f), new Vector3(4.5f, 4.8f, 0.2f), new Color(0.16f, 0.2f, 0.22f));
                var chimney = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
                chimney.name = "Factory Chimney";
                chimney.transform.SetParent(transform, false);
                chimney.transform.localPosition = new Vector3(x - 3.5f, 17f, 61f);
                chimney.transform.localScale = new Vector3(1.6f, 5f, 1.6f);
                chimney.GetComponent<Renderer>().sharedMaterial = BuildingArchitect.CreateMaterial(new Color(0.38f, 0.34f, 0.31f));
            }
            CreateDistrictSign("INDUSTRIAL ZONE", new Vector3(116f, 22f, 72f), new Color(0.93f, 0.7f, 0.42f));

            // Airport: a compact city runway, terminal and control tower.
            CreateBox("City Airport Runway", new Vector3(95f, 0.02f, 116f), new Vector3(128f, 0.16f, 22f), new Color(0.17f, 0.19f, 0.2f));
            for (int i = -5; i <= 5; i++)
                CreateBox("Runway Center Marking", new Vector3(95f + i * 10f, 0.12f, 116f), new Vector3(4.5f, 0.035f, 0.32f), new Color(0.9f, 0.89f, 0.78f));
            CreateBox("Airport Terminal", new Vector3(105f, 4.5f, 93f), new Vector3(42f, 9f, 16f), new Color(0.67f, 0.72f, 0.72f));
            CreateBox("Airport Glass Front", new Vector3(105f, 4.8f, 84.8f), new Vector3(34f, 6.5f, 0.16f), new Color(0.12f, 0.28f, 0.34f));
            CreateBox("Airport Control Tower", new Vector3(133f, 12f, 95f), new Vector3(5f, 24f, 5f), new Color(0.73f, 0.75f, 0.72f));
            CreateBox("Airport Control Room", new Vector3(133f, 24.5f, 95f), new Vector3(8f, 3f, 8f), new Color(0.15f, 0.3f, 0.36f));
            CreateDistrictSign("SAN VERO AIRPORT", new Vector3(105f, 15f, 91f), Color.white);

            // Affluent district: fenced plots and landscaped villas.
            for (int i = 0; i < 3; i++)
            {
                float x = 48f + i * 22f;
                float z = 64f;
                CreateBox("Villa", new Vector3(x, 4f, z), new Vector3(15f, 8f, 14f), new Color(0.82f, 0.77f, 0.66f));
                CreateBox("Villa Roof", new Vector3(x, 8.3f, z), new Vector3(16f, 0.6f, 15f), new Color(0.31f, 0.24f, 0.2f));
                CreateBox("Villa Garden", new Vector3(x, 0.02f, z - 12f), new Vector3(19f, 0.12f, 8f), new Color(0.22f, 0.42f, 0.24f));
                CreateTree(new Vector3(x - 6f, 0f, z - 12f), 0.85f);
                CreateTree(new Vector3(x + 6f, 0f, z - 12f), 0.85f);
            }
            CreateDistrictSign("HILLSIDE RESIDENCES", new Vector3(70f, 15f, 76f), new Color(0.96f, 0.88f, 0.7f));

            // Compact lower-income housing block with shared courtyard.
            CreateBox("Courtyard Housing A", new Vector3(-118f, 5f, 58f), new Vector3(22f, 10f, 14f), new Color(0.63f, 0.56f, 0.48f));
            CreateBox("Courtyard Housing B", new Vector3(-91f, 4f, 58f), new Vector3(22f, 8f, 14f), new Color(0.59f, 0.61f, 0.57f));
            CreateBox("Shared Courtyard", new Vector3(-105f, 0.02f, 77f), new Vector3(36f, 0.14f, 18f), new Color(0.35f, 0.39f, 0.31f));
            CreateDistrictSign("SOUTH QUARTER", new Vector3(-105f, 13f, 70f), new Color(0.9f, 0.82f, 0.68f));

            // Tourist strip and hotel cluster along the beach promenade.
            for (int i = 0; i < 3; i++)
            {
                float x = -46f + i * 42f;
                CreateBox("Seaside Hotel", new Vector3(x, 10f, -105f), new Vector3(24f, 20f + i * 3f, 17f), new Color(0.82f, 0.74f, 0.63f));
                CreateBox("Hotel Balcony Band", new Vector3(x, 7f, -96.2f), new Vector3(21f, 0.35f, 0.25f), new Color(0.25f, 0.39f, 0.44f));
            }
            CreateDistrictSign("MARINA RESORT", new Vector3(0f, 26f, -92f), new Color(1f, 0.91f, 0.7f));

            // Freight port with cranes and container stacks.
            CreateBox("Cargo Dock", new Vector3(137f, 0.15f, -86f), new Vector3(42f, 0.5f, 34f), new Color(0.37f, 0.39f, 0.38f));
            for (int i = 0; i < 6; i++)
            {
                Color container = i % 3 == 0 ? new Color(0.62f, 0.22f, 0.16f) :
                    i % 3 == 1 ? new Color(0.16f, 0.35f, 0.52f) : new Color(0.68f, 0.53f, 0.2f);
                CreateBox("Cargo Container", new Vector3(122f + (i % 3) * 11f, 2.2f, -93f + (i / 3) * 10f),
                    new Vector3(9.5f, 4.2f, 8f), container);
            }
            CreateBox("Port Crane Mast", new Vector3(157f, 12f, -84f), new Vector3(1.2f, 24f, 1.2f), new Color(0.86f, 0.65f, 0.18f));
            CreateBox("Port Crane Boom", new Vector3(145f, 24f, -84f), new Vector3(25f, 1.1f, 1.1f), new Color(0.86f, 0.65f, 0.18f));
            CreateDistrictSign("CARGO PORT", new Vector3(136f, 19f, -65f), Color.white);
        }

        private void CreateDistrictSign(string title, Vector3 position, Color color)
        {
            var sign = new GameObject("District Sign — " + title);
            sign.transform.SetParent(transform, false);
            sign.transform.localPosition = position;
            sign.transform.localRotation = Quaternion.Euler(0f, 180f, 0f);
            var text = sign.AddComponent<TextMesh>();
            text.text = title;
            text.anchor = TextAnchor.MiddleCenter;
            text.alignment = TextAlignment.Center;
            text.fontSize = 72;
            text.characterSize = 0.12f;
            text.color = color;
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


        private void BuildStreetFurniture()
        {
            for (int road = -2; road <= 2; road++)
            {
                float x = road * 57f;
                float z = road * 53f;
                for (int segment = -2; segment <= 2; segment++)
                {
                    float lampZ = segment * 43f;
                    CreateStreetLamp(new Vector3(x - 9f, 0f, lampZ));
                    CreateStreetLamp(new Vector3(x + 9f, 0f, lampZ + 18f));
                }
                for (int segment = -2; segment <= 2; segment++)
                {
                    float lampX = segment * 52f;
                    CreateStreetLamp(new Vector3(lampX, 0f, z - 9f));
                }
            }

            // Marked pedestrian crossings at the main intersections.
            for (int x = -2; x <= 2; x++)
            for (int z = -2; z <= 2; z++)
            {
                Vector3 center = new Vector3(x * 57f, 0.075f, z * 53f);
                for (int stripe = -3; stripe <= 3; stripe++)
                {
                    CreateBox("Crosswalk Stripe", center + new Vector3(stripe * 1.15f, 0f, -8.2f),
                        new Vector3(0.62f, 0.035f, 3.2f), new Color(0.88f, 0.87f, 0.8f));
                }
            }

            // A few parked cars make the first streets feel occupied.
            CreateParkedCar(new Vector3(-20f, 0f, 28f), new Color(0.72f, 0.18f, 0.14f), 90f);
            CreateParkedCar(new Vector3(21f, 0f, 29f), new Color(0.14f, 0.28f, 0.62f), 90f);
            CreateParkedCar(new Vector3(-75f, 0f, -24f), new Color(0.76f, 0.72f, 0.58f), 0f);
            CreateParkedCar(new Vector3(82f, 0f, 77f), new Color(0.18f, 0.2f, 0.22f), 180f);
            CreateParkedCar(new Vector3(65f, 0f, -77f), new Color(0.15f, 0.48f, 0.38f), 0f);
        }

        private void CreateStreetLamp(Vector3 position)
        {
            CreateBox("Street Lamp Pole", position + new Vector3(0f, 3.1f, 0f),
                new Vector3(0.18f, 6.2f, 0.18f), new Color(0.16f, 0.19f, 0.22f));
            CreateBox("Street Lamp Arm", position + new Vector3(0.75f, 6.0f, 0f),
                new Vector3(1.6f, 0.16f, 0.16f), new Color(0.16f, 0.19f, 0.22f));
            var bulb = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            bulb.name = "Street Lamp";
            bulb.transform.SetParent(transform, false);
            bulb.transform.localPosition = position + new Vector3(1.45f, 5.85f, 0f);
            bulb.transform.localScale = new Vector3(0.48f, 0.22f, 0.48f);
            Material glow = BuildingArchitect.CreateMaterial(new Color(1f, 0.82f, 0.52f));
            if (glow.HasProperty("_EmissionColor"))
            {
                glow.EnableKeyword("_EMISSION");
                glow.SetColor("_EmissionColor", new Color(1f, 0.55f, 0.2f) * 1.8f);
            }
            bulb.GetComponent<Renderer>().sharedMaterial = glow;
        }

        private void BuildCentralPark()
        {
            CreateBox("Palm Garden Park", new Vector3(-143f, -0.015f, -92f),
                new Vector3(58f, 0.16f, 66f), new Color(0.24f, 0.43f, 0.27f));
            for (int i = 0; i < 18; i++)
            {
                float x = -165f + (i % 6) * 8.2f;
                float z = -116f + (i / 6) * 21f;
                CreateTree(new Vector3(x, 0f, z), 1f + (i % 3) * 0.12f);
            }
            for (int i = 0; i < 5; i++)
            {
                float x = -160f + i * 8f;
                CreateBox("Park Bench Seat", new Vector3(x, 0.62f, -84f), new Vector3(3.2f, 0.18f, 0.72f), new Color(0.38f, 0.23f, 0.13f));
                CreateBox("Park Bench Back", new Vector3(x, 1.12f, -84.3f), new Vector3(3.2f, 0.9f, 0.18f), new Color(0.38f, 0.23f, 0.13f));
            }
        }

        private void CreateTree(Vector3 position, float scale)
        {
            var trunk = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
            trunk.name = "Park Tree Trunk";
            trunk.transform.SetParent(transform, false);
            trunk.transform.localPosition = position + new Vector3(0f, 1.6f * scale, 0f);
            trunk.transform.localScale = new Vector3(0.55f * scale, 1.6f * scale, 0.55f * scale);
            trunk.GetComponent<Renderer>().sharedMaterial = BuildingArchitect.CreateMaterial(new Color(0.31f, 0.2f, 0.12f));

            var crown = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            crown.name = "Park Tree Crown";
            crown.transform.SetParent(transform, false);
            crown.transform.localPosition = position + new Vector3(0f, 4.0f * scale, 0f);
            crown.transform.localScale = new Vector3(3.3f * scale, 3.0f * scale, 3.3f * scale);
            crown.GetComponent<Renderer>().sharedMaterial = BuildingArchitect.CreateMaterial(new Color(0.16f, 0.38f, 0.2f));
        }

        private void BuildCanal()
        {
            CreateBox("San Vero Canal Water", new Vector3(145f, -0.045f, -8f),
                new Vector3(11f, 0.08f, 205f), new Color(0.08f, 0.42f, 0.56f));
            CreateBox("Canal East Embankment", new Vector3(152f, 0.12f, -8f),
                new Vector3(2f, 0.55f, 210f), new Color(0.53f, 0.53f, 0.48f));
            CreateBox("Canal West Embankment", new Vector3(138f, 0.12f, -8f),
                new Vector3(2f, 0.55f, 210f), new Color(0.53f, 0.53f, 0.48f));
            for (int i = -1; i <= 1; i++)
            {
                float z = i * 64f;
                CreateBox("Canal Footbridge", new Vector3(145f, 0.38f, z),
                    new Vector3(16f, 0.55f, 5f), new Color(0.42f, 0.4f, 0.34f));
                CreateBox("Canal Footbridge Rail", new Vector3(145f, 1.1f, z - 2.2f),
                    new Vector3(16f, 0.12f, 0.12f), new Color(0.17f, 0.2f, 0.22f));
                CreateBox("Canal Footbridge Rail", new Vector3(145f, 1.1f, z + 2.2f),
                    new Vector3(16f, 0.12f, 0.12f), new Color(0.17f, 0.2f, 0.22f));
            }
        }

        private void BuildWaterfront()
        {
            CreateBox("South Beach Sand", new Vector3(0f, -0.035f, -139f),
                new Vector3(170f, 0.12f, 24f), new Color(0.82f, 0.72f, 0.52f));
            CreateBox("Beach Promenade", new Vector3(0f, 0.035f, -122f),
                new Vector3(180f, 0.22f, 5f), new Color(0.67f, 0.62f, 0.52f));
            for (int i = -4; i <= 4; i++)
            {
                CreateBox("Beach Umbrella Pole", new Vector3(i * 17f, 1.4f, -140f),
                    new Vector3(0.12f, 2.8f, 0.12f), new Color(0.88f, 0.86f, 0.78f));
                CreateBox("Beach Umbrella Canopy", new Vector3(i * 17f, 2.85f, -140f),
                    new Vector3(4.4f, 0.18f, 3.5f), i % 2 == 0 ? new Color(0.85f, 0.28f, 0.2f) : new Color(0.18f, 0.48f, 0.72f));
            }
            CreateBox("Tourist Harbor Pier", new Vector3(118f, 0.28f, -105f),
                new Vector3(34f, 0.65f, 8f), new Color(0.38f, 0.29f, 0.2f));
            for (int i = 0; i < 4; i++)
            {
                CreateBox("Harbor Mooring Post", new Vector3(105f + i * 9f, 1.1f, -109f),
                    new Vector3(0.55f, 2.2f, 0.55f), new Color(0.24f, 0.22f, 0.18f));
            }
        }

        private void CreateParkedCar(Vector3 position, Color paint, float yaw)
        {
            var car = new GameObject("Parked City Car");
            car.transform.SetParent(transform, false);
            car.transform.localPosition = position;
            car.transform.localRotation = Quaternion.Euler(0f, yaw, 0f);
            CreateCarPart(car.transform, "Car Body", new Vector3(0f, 0.72f, 0f), new Vector3(1.9f, 0.85f, 4.2f), paint);
            CreateCarPart(car.transform, "Car Cabin Frame", new Vector3(0f, 1.35f, -0.15f), new Vector3(1.58f, 0.72f, 2.25f), Color.Lerp(paint, Color.black, 0.12f));
            CreateCarPart(car.transform, "Car Roof", new Vector3(0f, 1.76f, -0.15f), new Vector3(1.5f, 0.18f, 1.82f), paint);
            GameObject windshield = CreateCarPart(car.transform, "Front Windshield", new Vector3(0f, 1.42f, 0.82f), new Vector3(1.42f, 0.72f, 0.12f), new Color(0.08f, 0.19f, 0.25f));
            windshield.transform.localRotation = Quaternion.Euler(18f, 0f, 0f);
            GameObject rearGlass = CreateCarPart(car.transform, "Rear Window", new Vector3(0f, 1.42f, -1.1f), new Vector3(1.38f, 0.68f, 0.12f), new Color(0.08f, 0.19f, 0.25f));
            rearGlass.transform.localRotation = Quaternion.Euler(-18f, 0f, 0f);
            for (int side = -1; side <= 1; side += 2)
            {
                CreateCarPart(car.transform, "Side Window Front", new Vector3(side * 0.8f, 1.45f, 0.35f), new Vector3(0.06f, 0.5f, 0.72f), new Color(0.08f, 0.19f, 0.25f));
                CreateCarPart(car.transform, "Side Window Rear", new Vector3(side * 0.8f, 1.45f, -0.55f), new Vector3(0.06f, 0.5f, 0.62f), new Color(0.08f, 0.19f, 0.25f));
                CreateCarPart(car.transform, "Door Handle", new Vector3(side * 0.97f, 1.0f, -0.1f), new Vector3(0.05f, 0.08f, 0.35f), new Color(0.72f, 0.72f, 0.68f));
            }
            for (int side = -1; side <= 1; side += 2)
            {
                CreateCarPart(car.transform, "Headlight", new Vector3(side * 0.58f, 0.82f, 2.13f), new Vector3(0.48f, 0.28f, 0.08f), new Color(1f, 0.88f, 0.58f));
                CreateCarPart(car.transform, "Tail Light", new Vector3(side * 0.58f, 0.82f, -2.13f), new Vector3(0.42f, 0.3f, 0.08f), new Color(0.8f, 0.08f, 0.06f));
            }
            CreateCarPart(car.transform, "Front Bumper", new Vector3(0f, 0.48f, 2.12f), new Vector3(1.8f, 0.3f, 0.2f), new Color(0.16f, 0.18f, 0.2f));
            CreateCarPart(car.transform, "Rear Bumper", new Vector3(0f, 0.48f, -2.12f), new Vector3(1.8f, 0.3f, 0.2f), new Color(0.16f, 0.18f, 0.2f));
            for (int x = -1; x <= 1; x += 2)
            for (int z = -1; z <= 1; z += 2)
            {
                var wheel = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
                wheel.name = "Car Wheel";
                wheel.transform.SetParent(car.transform, false);
                wheel.transform.localPosition = new Vector3(z * 0.98f, 0.43f, x * 1.35f);
                wheel.transform.localRotation = Quaternion.Euler(0f, 0f, 90f);
                wheel.transform.localScale = new Vector3(0.72f, 0.24f, 0.72f);
                wheel.GetComponent<Renderer>().sharedMaterial = BuildingArchitect.CreateMaterial(new Color(0.07f, 0.08f, 0.09f));
            }
            car.AddComponent<VehicleController>();
        }

        private GameObject CreateCarPart(Transform parent, string name, Vector3 localPosition, Vector3 scale, Color color)
        {
            var part = GameObject.CreatePrimitive(PrimitiveType.Cube);
            part.name = name;
            part.transform.SetParent(parent, false);
            part.transform.localPosition = localPosition;
            part.transform.localScale = scale;
            part.GetComponent<Renderer>().sharedMaterial = BuildingArchitect.CreateMaterial(color);
            return part;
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
