using UnityEngine;

namespace SanVero
{
    /// <summary>Simple hinged building door controlled by the player's interact action.</summary>
    public sealed class DoorInteractable : MonoBehaviour
    {
        [SerializeField] private float openAngle = 100f;
        [SerializeField] private float animationSpeed = 5f;
        private Quaternion closedRotation;
        private Quaternion targetRotation;
        private bool isOpen;

        private void Awake()
        {
            closedRotation = transform.localRotation;
            targetRotation = closedRotation;
        }

        private void Update()
        {
            transform.localRotation = Quaternion.Slerp(transform.localRotation, targetRotation,
                1f - Mathf.Exp(-animationSpeed * Time.deltaTime));
        }

        public void Interact()
        {
            isOpen = !isOpen;
            targetRotation = closedRotation * Quaternion.Euler(0f, isOpen ? openAngle : 0f, 0f);
        }
    }
}
