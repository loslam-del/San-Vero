using UnityEngine;

namespace SanVero
{
    [RequireComponent(typeof(CharacterController))]
    public sealed class FirstPersonController : MonoBehaviour
    {
        [Header("Movement")]
        [SerializeField] private float walkSpeed = 5.2f;
        [SerializeField] private float sprintSpeed = 8.1f;
        [SerializeField] private float jumpHeight = 1.25f;
        [SerializeField] private float gravity = -22f;
        [Header("Look")]
        [SerializeField] private float mouseSensitivity = 2.1f;
        [SerializeField] private float touchSensitivity = 0.12f;

        private CharacterController controller;
        private Camera playerCamera;
        private float pitch;
        private float verticalSpeed;
        private Vector2 moveInput;
        private Vector2 lookInput;
        private bool sprintHeld;
        private bool sprintTouchHeld;
        private bool jumpQueued;
        private int moveFinger = -1;
        private int lookFinger = -1;
        private Vector2 moveOrigin;
        private Vector2 previousLookPosition;
        private VehicleController currentVehicle;
        public bool IsInVehicle => currentVehicle != null;
        private float vehicleCameraYaw;
        private float vehicleCameraPitch;
        private float heroSpeedMultiplier = 1f;
        private float peakFallSpeed;

        private void Awake()
        {
            controller = GetComponent<CharacterController>();
            controller.height = 1.82f;
            controller.radius = 0.34f;
            controller.center = new Vector3(0f, 0.91f, 0f);
            controller.stepOffset = 0.32f;

            var cameraObject = new GameObject("First Person Camera");
            cameraObject.transform.SetParent(transform, false);
            cameraObject.transform.localPosition = new Vector3(0f, 1.62f, 0f);
            playerCamera = cameraObject.AddComponent<Camera>();
            playerCamera.fieldOfView = 76f;
            playerCamera.nearClipPlane = 0.08f;
            playerCamera.farClipPlane = 650f;
            playerCamera.tag = "MainCamera";
            cameraObject.AddComponent<AudioListener>();

            Cursor.lockState = CursorLockMode.Locked;
            Cursor.visible = false;
        }

        private void Update()
        {
            if (currentVehicle != null)
            {
                if (Application.isMobilePlatform) ReadVehicleTouchLook();
                else lookInput = new Vector2(Input.GetAxis("Mouse X") * mouseSensitivity,
                                             Input.GetAxis("Mouse Y") * mouseSensitivity);
                ApplyVehicleLook();
                return;
            }
            ReadDesktopInput();
            ReadTouchInput();
            ApplyLook();

            Vector3 forward = transform.forward;
            Vector3 right = transform.right;
            Vector3 horizontal = (forward * moveInput.y + right * moveInput.x);
            if (horizontal.sqrMagnitude > 1f) horizontal.Normalize();

            float speed = (sprintHeld ? sprintSpeed : walkSpeed) * heroSpeedMultiplier;
            bool groundedBeforeMove = controller.isGrounded;
            if (groundedBeforeMove && verticalSpeed < 0f)
            {
                verticalSpeed = -2f;
                peakFallSpeed = 0f;
            }
            if (jumpQueued && groundedBeforeMove) verticalSpeed = Mathf.Sqrt(jumpHeight * -2f * gravity);
            jumpQueued = false;
            verticalSpeed += gravity * Time.deltaTime;

            Vector3 velocity = horizontal * speed;
            velocity.y = verticalSpeed;
            if (!groundedBeforeMove && verticalSpeed < 0f)
                peakFallSpeed = Mathf.Max(peakFallSpeed, -verticalSpeed);
            controller.Move(velocity * Time.deltaTime);
            bool groundedAfterMove = controller.isGrounded;
            if (groundedAfterMove && !groundedBeforeMove && peakFallSpeed > 13.5f)
            {
                PlayerVitalsSystem vitals = GetComponent<PlayerVitalsSystem>();
                if (vitals != null) vitals.ApplyDamage(Mathf.Clamp((peakFallSpeed - 13.5f) * 4.5f, 0f, 70f));
            }
            if (groundedAfterMove) peakFallSpeed = 0f;
        }

        private void ReadDesktopInput()
        {
            if (Input.GetMouseButtonDown(0) && !Application.isMobilePlatform)
            {
                Cursor.lockState = CursorLockMode.Locked;
                Cursor.visible = false;
            }

            moveInput = new Vector2(Input.GetAxisRaw("Horizontal"), Input.GetAxisRaw("Vertical"));
            lookInput = new Vector2(Input.GetAxis("Mouse X") * mouseSensitivity,
                                     Input.GetAxis("Mouse Y") * mouseSensitivity);
            sprintHeld = Input.GetKey(KeyCode.LeftShift) || sprintTouchHeld;
            if (Input.GetKeyDown(KeyCode.Space)) jumpQueued = true;
            if (Input.GetKeyDown(KeyCode.E)) TryInteract();
        }

        private void ReadTouchInput()
        {
            if (Input.touchCount == 0) return;
            foreach (Touch touch in Input.touches)
            {
                Vector2 position = touch.position;
                if (IsTouchOnActionButton(position))
                {
                    if (touch.phase == TouchPhase.Began && IsTouchOnJumpButton(position)) jumpQueued = true;
                    continue;
                }
                if (touch.phase == TouchPhase.Began)
                {
                    if (position.x < Screen.width * 0.48f && moveFinger == -1)
                    {
                        moveFinger = touch.fingerId;
                        moveOrigin = position;
                    }
                    else if (position.x >= Screen.width * 0.48f && lookFinger == -1)
                    {
                        lookFinger = touch.fingerId;
                        previousLookPosition = position;
                    }
                }
                else if (touch.fingerId == moveFinger)
                {
                    Vector2 delta = (position - moveOrigin) / Mathf.Max(1f, Screen.height * 0.13f);
                    moveInput = Vector2.ClampMagnitude(delta, 1f);
                    if (touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled)
                    {
                        moveFinger = -1;
                        moveInput = Vector2.zero;
                    }
                }
                else if (touch.fingerId == lookFinger)
                {
                    Vector2 delta = position - previousLookPosition;
                    lookInput += new Vector2(delta.x, delta.y) * touchSensitivity;
                    previousLookPosition = position;
                    if (touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled)
                    {
                        lookFinger = -1;
                    }
                }
            }
        }

        private void ApplyLook()
        {
            transform.Rotate(Vector3.up * lookInput.x, Space.World);
            pitch = Mathf.Clamp(pitch - lookInput.y, -82f, 82f);
            playerCamera.transform.localRotation = Quaternion.Euler(pitch, 0f, 0f);
            lookInput = Vector2.zero;
        }

        private Vector2 ToGuiPosition(Vector2 screenPosition) =>
            new Vector2(screenPosition.x, Screen.height - screenPosition.y);

        private bool IsTouchOnJumpButton(Vector2 screenPosition) =>
            new Rect(Screen.width - 172f, Screen.height - 148f, 148f, 126f).Contains(ToGuiPosition(screenPosition));

        private bool IsTouchOnActionButton(Vector2 screenPosition)
        {
            Vector2 guiPosition = ToGuiPosition(screenPosition);
            return IsTouchOnJumpButton(screenPosition) ||
                   new Rect(Screen.width - 330f, Screen.height - 118f, 140f, 88f).Contains(guiPosition) ||
                   new Rect(Screen.width - 172f, Screen.height - 292f, 148f, 104f).Contains(guiPosition) ||
                   new Rect(Screen.width - 260f, 62f, 122f, 46f).Contains(guiPosition) ||
                   new Rect(Screen.width - 148f, 62f, 132f, 46f).Contains(guiPosition) ||
                   new Rect(Screen.width - 250f, 18f, 250f, 84f).Contains(guiPosition) ||
                   new Rect(Screen.width * 0.38f, Screen.height - 72f, 390f, 64f).Contains(guiPosition);
        }

        private void OnGUI()
        {
            if (!Application.isMobilePlatform) return;
            Color old = GUI.color;
            GUI.color = new Color(0.08f, 0.12f, 0.16f, 0.62f);
            GUI.Box(new Rect(24f, Screen.height - 174f, 190f, 150f), "MOVE");
            GUI.Box(new Rect(Screen.width * 0.55f, 24f, Screen.width * 0.36f, Screen.height - 210f), "LOOK");
            GUI.color = new Color(0.12f, 0.18f, 0.22f, 0.82f);
            if (currentVehicle == null)
            {
                if (GUI.Button(new Rect(Screen.width - 172f, Screen.height - 148f, 148f, 126f), "JUMP")) jumpQueued = true;
                if (GUI.Button(new Rect(Screen.width - 172f, Screen.height - 262f, 148f, 96f), "INTERACT")) TryInteract();
                sprintTouchHeld = GUI.RepeatButton(new Rect(Screen.width - 330f, Screen.height - 118f, 140f, 88f), "RUN");
            }
            // VehicleController draws the dedicated vehicle exit control.
            GUI.color = old;
        }

        private void ReadVehicleTouchLook()
        {
            foreach (Touch touch in Input.touches)
            {
                Vector2 gui = new Vector2(touch.position.x, Screen.height - touch.position.y);
                bool onControl = new Rect(0f, Screen.height - 155f, 260f, 155f).Contains(gui) ||
                                 new Rect(Screen.width - 290f, Screen.height - 270f, 290f, 270f).Contains(gui) ||
                                 new Rect(Screen.width - 135f, 0f, 135f, 110f).Contains(gui);
                if (onControl) continue;
                if (touch.phase == TouchPhase.Began && lookFinger == -1)
                {
                    lookFinger = touch.fingerId;
                    previousLookPosition = touch.position;
                }
                else if (touch.fingerId == lookFinger)
                {
                    Vector2 delta = touch.position - previousLookPosition;
                    lookInput += delta * touchSensitivity;
                    previousLookPosition = touch.position;
                    if (touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled)
                        lookFinger = -1;
                }
            }
        }

        private void ApplyVehicleLook()
        {
            vehicleCameraYaw = Mathf.Clamp(vehicleCameraYaw + lookInput.x, -100f, 100f);
            vehicleCameraPitch = Mathf.Clamp(vehicleCameraPitch - lookInput.y, -35f, 35f);
            playerCamera.transform.localRotation = Quaternion.Euler(vehicleCameraPitch, vehicleCameraYaw, 0f);
            lookInput = Vector2.zero;
        }

        private void TryInteract()
        {
            if (playerCamera == null) return;
            Ray ray = playerCamera.ViewportPointToRay(new Vector3(0.5f, 0.5f, 0f));
            if (Physics.Raycast(ray, out RaycastHit hit, 3.2f))
            {
                HealthStation healthStation = hit.collider.GetComponentInParent<HealthStation>();
                if (healthStation != null) { healthStation.Interact(); return; }
                DoorInteractable door = hit.collider.GetComponentInParent<DoorInteractable>();
                if (door != null) { door.Interact(); return; }
                VehicleController vehicle = hit.collider.GetComponentInParent<VehicleController>();
                if (vehicle != null) { vehicle.Interact(this); return; }
                StreetCitizen citizen = hit.collider.GetComponentInParent<StreetCitizen>();
                if (citizen != null) { citizen.Interact(); return; }
                CityPet pet = hit.collider.GetComponentInParent<CityPet>();
                if (pet != null) { pet.Interact(); return; }
                StoryActor storyActor = hit.collider.GetComponentInParent<StoryActor>();
                if (storyActor != null) storyActor.Interact();
            }
        }

        public void EnterVehicle(VehicleController vehicle, Transform seat)
        {
            currentVehicle = vehicle;
            moveInput = Vector2.zero;
            controller.enabled = false;
            transform.SetParent(seat, false);
            transform.localPosition = Vector3.zero;
            playerCamera.transform.SetParent(seat, false);
            playerCamera.transform.localPosition = new Vector3(0f, 1.22f, -0.08f);
            vehicleCameraYaw = 0f;
            vehicleCameraPitch = 0f;
            playerCamera.transform.localRotation = Quaternion.identity;
        }

        public void ExitVehicle(VehicleController vehicle, Vector3 position)
        {
            if (currentVehicle != vehicle) return;
            transform.SetParent(null, true);
            transform.position = position;
            transform.rotation = Quaternion.Euler(0f, vehicle.transform.eulerAngles.y, 0f);
            playerCamera.transform.SetParent(transform, false);
            playerCamera.transform.localPosition = new Vector3(0f, 1.62f, 0f);
            playerCamera.transform.localRotation = Quaternion.identity;
            controller.enabled = true;
            currentVehicle = null;
        }

        public void SetMoveInput(Vector2 value) => moveInput = Vector2.ClampMagnitude(value, 1f);
        public void SetSprint(bool value) => sprintHeld = value;
        public void QueueJump() => jumpQueued = true;

        public void SetHeroSpeedMultiplier(float value) => heroSpeedMultiplier = Mathf.Clamp(value, 0.5f, 2f);

        public void PerformDash(float distance)
        {
            if (controller == null || !controller.enabled || currentVehicle != null) return;
            Vector3 dash = transform.forward * Mathf.Clamp(distance, 0f, 10f);
            controller.Move(dash);
        }

        public void ExitCurrentVehicle()
        {
            if (currentVehicle != null) currentVehicle.ExitDriver();
        }

        public void ResetForNewGame(Vector3 position, float yaw)
        {
            ExitCurrentVehicle();
            controller.enabled = false;
            transform.SetParent(null, true);
            transform.position = position;
            transform.rotation = Quaternion.Euler(0f, yaw, 0f);
            pitch = 0f;
            verticalSpeed = 0f;
            peakFallSpeed = 0f;
            moveInput = Vector2.zero;
            lookInput = Vector2.zero;
            jumpQueued = false;
            moveFinger = -1;
            lookFinger = -1;
            sprintHeld = false;
            sprintTouchHeld = false;
            if (playerCamera != null) playerCamera.transform.localRotation = Quaternion.identity;
            controller.enabled = true;
            enabled = true;
        }

        public void TeleportTo(Vector3 position, float yaw)
        {
            if (currentVehicle != null) return;
            bool wasEnabled = controller.enabled;
            controller.enabled = false;
            transform.SetParent(null, true);
            transform.position = position;
            transform.rotation = Quaternion.Euler(0f, yaw, 0f);
            verticalSpeed = 0f;
            controller.enabled = wasEnabled;
        }
    }
}
