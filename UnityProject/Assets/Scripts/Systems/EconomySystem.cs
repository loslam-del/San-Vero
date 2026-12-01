using System;
using UnityEngine;

namespace SanVero
{
    public sealed class EconomySystem : MonoBehaviour
    {
        [SerializeField] private int startingMoney = 500;
        public int Balance { get; private set; }
        public event Action<int> BalanceChanged;

        private void Awake()
        {
            Balance = PlayerPrefs.GetInt("SanVero.Money", startingMoney);
        }

        public void ResetToStartingBalance()
        {
            Balance = Mathf.Max(0, startingMoney);
            Save();
        }

        public void AddMoney(int amount)
        {
            if (amount <= 0) return;
            Balance = (int)Math.Min(int.MaxValue, (long)Balance + amount);
            Save();
        }

        public bool TrySpend(int amount)
        {
            if (amount <= 0 || Balance < amount) return false;
            Balance -= amount;
            Save();
            return true;
        }

        public void SetBalance(int amount)
        {
            Balance = Mathf.Max(0, amount);
            Save();
        }

        private void Save()
        {
            PlayerPrefs.SetInt("SanVero.Money", Balance);
            PlayerPrefs.Save();
            BalanceChanged?.Invoke(Balance);
        }
    }
}
