using System.Collections.Generic;
using UnityEngine;

namespace SanVero
{
    /// <summary>Arcade-style four-wheel vehicle using Unity WheelColliders.</summary>
    [RequireComponent(typeof(Rigidbody))]
    public sealed class VehicleController : MonoBehaviour
    {
        [SerializeField] private float motorTorque = 1550f;
        [SerializeField] private float brakeTorque = 3200f;
        [SerializeField] private float maximumSteerAngle = 30f;
        [SerializeField] private float maximumSpeedKph = 125f;
        private readonly List<WheelCollider> wheels = new List<WheelCollider>();
        private readonly List<Transform> wheelVisuals = new List<Transform>();
        private WheelCollider frontLeft, frontRight, rearLeft, rearRight;
        private Transform driverSeat;
        private FirstPersonController driver;
        private Rigidbody body;

        private void Awake()
        {
            body = GetComponent<Rigidbody>();
            body.mass = 1250f;
            body.drag = 0.025f;
            body.angularDrag = 0.65f;
            body.centerOfMass = new Vector3(0f, -0.42f, 0.05f);
            body.interpolation = RigidbodyInterpolation.Interpolate;
            body.collisionDetectionMode = CollisionDetectionMode.ContinuousDynamic;
            BuildWheelColliders();
            var seat = new GameObject("Driver Seat");
            seat.transform.SetParent(transform, false);
            seat.transform.localPosition = new Vector3(0f, 1.05f, -0.25f);
            driverSeat = seat.transform;
        }

        private void BuildWheelColliders()
        {
            Transform[] children = GetComponentsInChildren<Transform>();
            foreach (Transform child in children)
            {
                if (child == transform || child.name != "Car Wheel") continue;
                wheelVisuals.Add(child);
                var wheelObject = new GameObject(child.name + " Collider");
                wheelObject.transform.SetParent(transform, false);
                wheelObject.transform.localPosition = child.localPosition;
                var wheel = wheelObject.AddComponent<WheelCollider>();
                wheel.radius = 0.36f;
                wheel.suspensionDistance = 0.2f;
                wheel.mass = 24f;
                wheel.wheelDampingRate = 1.2f;
                JointSpring spring = wheel.suspensionSpring;
                spring.spring = 32000f;
                spring.damper = 4200f;
                spring.targetPosition = 0.5f;
                wheel.suspensionSpring = spring;
                wheel.forwardFriction = MakeFriction(1.15f, 0.9f);
                wheel.sidewaysFriction = MakeFriction(1.25f, 0.85f);
                wheels.Add(wheel);
            }

            wheels.Sort((a, b) => a.transform.localPosition.x.CompareTo(b.transform.localPosition.x));
            // Visual wheels are sorted to match collider order by their local X/Z coordinates.
            wheelVisuals.Sort((a, b) =>
            {
                int x = a.localPosition.x.CompareTo(b.localPosition.x);
                return x != 0 ? x : a.localPosition.z.CompareTo(b.localPosition.z);
            });

            foreach (WheelCollider wheel in wheels)
            {
                Vector3 p = wheel.transform.localPosition;
                if (p.x < 0f && p.z > 0f) frontLeft = wheel;
                else if (p.x > 0f && p.z > 0f) frontRight = wheel;
                else if (p.x < 0f) rearLeft = wheel;
                else rearRight = wheel;
            }
        }

        private WheelFrictionCurve MakeFriction(float stiffness, float extremum)
        {
            WheelFrictionCurve curve = new WheelFrictionCurve();
            curve.extremumSlip = 0.35f;
            curve.extremumValue = extremum;
            curve.asymptoteSlip = 0.8f;
            curve.asymptoteValue = extremum * 0.72f;
            curve.stiffness = stiffness;
            return curve;
        }

        private void Update()
        {
            if (driver == null) return;
            if (Input.GetKeyDown(KeyCode.F)) ExitDriver();
            float speed = body.velocity.magnitude * 3.6f;
            float steer = Input.GetAxis("Horizontal") * maximumSteerAngle;
            float throttle = Input.GetAxis("Vertical");
            float brake = Input.GetKey(KeyCode.Space) ? brakeTorque : 0f;

            if (frontLeft != null) frontLeft.steerAngle = steer;
            if (frontRight != null) frontRight.steerAngle = steer;

            float torque = speed < maximumSpeedKph || throttle < 0f ? throttle * motorTorque : 0f;
            if (rearLeft != null) { rearLeft.motorTorque = torque; rearLeft.brakeTorque = brake; }
            if (rearRight != null) { rearRight.motorTorque = torque; rearRight.brakeTorque = brake; }
            if (frontLeft != null) frontLeft.brakeTorque = brake;
            if (frontRight != null) frontRight.brakeTorque = brake;
        }

        private void LateUpdate()
        {
            int count = Mathf.Min(wheels.Count, wheelVisuals.Count);
            for (int i = 0; i < count; i++)
            {
                wheels[i].GetWorldPose(out Vector3 position, out Quaternion rotation);
                wheelVisuals[i].SetPositionAndRotation(position, rotation * Quaternion.Euler(0f, 0f, 90f));
            }
        }

        public void Interact(FirstPersonController player)
        {
            if (driver != null || player == null) return;
            driver = player;
            player.EnterVehicle(this, driverSeat);
        }

        public void ExitDriver()
        {
            if (driver == null) return;
            FirstPersonController exiting = driver;
            driver = null;
            Vector3 exitPosition = transform.position + transform.right * 2.2f + Vector3.up * 0.15f;
            exiting.ExitVehicle(this, exitPosition);
        }
    }
}
