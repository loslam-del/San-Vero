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
        private float mobileThrottle;
        private float mobileSteer;
        private bool mobileBrake;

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
                Collider visualCollider = child.GetComponent<Collider>();
                if (visualCollider != null) Object.Destroy(visualCollider);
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

            wheels.Sort((a, b) =>
            {
                int x = a.transform.localPosition.x.CompareTo(b.transform.localPosition.x);
                return x != 0 ? x : b.transform.localPosition.z.CompareTo(a.transform.localPosition.z);
            });
            // Visual wheels are sorted to match collider order by their local X/Z coordinates.
            wheelVisuals.Sort((a, b) =>
            {
                int x = a.localPosition.x.CompareTo(b.localPosition.x);
                return x != 0 ? x : b.localPosition.z.CompareTo(a.localPosition.z);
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
            if (driver == null || Time.timeScale <= 0f) return;
            if (Input.GetKeyDown(KeyCode.F)) ExitDriver();
            float speed = body.velocity.magnitude * 3.6f;
            float steerInput = Application.isMobilePlatform ? mobileSteer : Input.GetAxis("Horizontal");
            float throttleInput = Application.isMobilePlatform ? mobileThrottle : Input.GetAxis("Vertical");
            float steer = steerInput * maximumSteerAngle;
            float throttle = throttleInput;
            float brake = (Input.GetKey(KeyCode.Space) || mobileBrake) ? brakeTorque : 0f;

            if (frontLeft != null) frontLeft.steerAngle = steer;
            if (frontRight != null) frontRight.steerAngle = steer;

            float torque = speed < maximumSpeedKph || throttle < 0f ? throttle * motorTorque : 0f;
            if (rearLeft != null) { rearLeft.motorTorque = torque; rearLeft.brakeTorque = brake; }
            if (rearRight != null) { rearRight.motorTorque = torque; rearRight.brakeTorque = brake; }
            if (frontLeft != null) frontLeft.brakeTorque = brake;
            if (frontRight != null) frontRight.brakeTorque = brake;
        }

        private void OnGUI()
        {
            if (!Application.isMobilePlatform || driver == null || Time.timeScale <= 0f) return;
            mobileSteer = 0f;
            mobileThrottle = 0f;
            mobileBrake = false;
            float bottom = Screen.height - 138f;
            if (GUI.RepeatButton(new Rect(24f, bottom, 105f, 105f), "LEFT")) mobileSteer = -1f;
            if (GUI.RepeatButton(new Rect(142f, bottom, 105f, 105f), "RIGHT")) mobileSteer = 1f;
            if (GUI.RepeatButton(new Rect(Screen.width - 145f, bottom - 118f, 120f, 105f), "GAS")) mobileThrottle = 1f;
            if (GUI.RepeatButton(new Rect(Screen.width - 280f, bottom - 118f, 120f, 105f), "REVERSE")) mobileThrottle = -1f;
            if (GUI.RepeatButton(new Rect(Screen.width - 280f, bottom, 120f, 105f), "BRAKE")) mobileBrake = true;
            if (GUI.Button(new Rect(Screen.width - 125f, 24f, 105f, 72f), "EXIT")) ExitDriver();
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
