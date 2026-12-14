using Godot;
using WastelandARPG.Core;
using WastelandARPG.Data;

namespace WastelandARPG.Entities
{
    public partial class PlayerBioGraftExtension : Node
    {
        [Export] public LimbGraftController GraftController { get; set; }
        [Export] public float CurrentEnergy { get; set; } = 100f;
        [Export] public float MaxEnergy { get; set; } = 100f;

        // 现实穿越者核心被动：绝对理性，免疫一切 SAN 值 / 精神污染攻击
        public bool IsSanityImmunized => true;

        /// <summary>
        /// 当敌人尝试施加精神/SAN值攻击时调用：免疫理智损失，并反向吸收转化为能量
        /// </summary>
        public void ReceiveSanityAttack(float psychicIntensity)
        {
            if (IsSanityImmunized)
            {
                float absorbedEnergy = psychicIntensity * 0.5f;
                CurrentEnergy = Mathf.Min(MaxEnergy, CurrentEnergy + absorbedEnergy);
                GD.Print($"[绝对理性] 免疫精神污染，反向吸收 {absorbedEnergy:F1} 点灵能！");
            }
        }

        /// <summary>
        /// 击杀外星生物后拾取并嫁接残肢器官
        /// </summary>
        public void PickUpAndGraftSpecimen(EquipmentItem uniqueOrgan, PackedScene organMeshScene = null)
        {
            if (GraftController == null || uniqueOrgan == null) return;

            if (uniqueOrgan.Slot == EquipSlotType.MainWeapon || uniqueOrgan.Slot == EquipSlotType.Gloves)
            {
                PackedScene sceneToLoad = organMeshScene;
                if (sceneToLoad == null)
                {
                    string limbPath = $"res://Assets/Weapons_And_Loot/Model_{uniqueOrgan.ItemName}.tscn";
                    if (ResourceLoader.Exists(limbPath))
                    {
                        sceneToLoad = GD.Load<PackedScene>(limbPath);
                    }
                }

                if (sceneToLoad != null)
                {
                    Color glowColor = uniqueOrgan.IsUnique ? new Color("00e5ff") : new Color("b829ff");
                    GraftController.GraftAlienLimb(sceneToLoad, glowColor);
                    GD.Print($"[生物嫁接] 成功将外星残肢 [{uniqueOrgan.ItemName}] 接驳至左前臂神经接口！");
                }
            }

            CombatEventBus.Instance?.EmitSignal(CombatEventBus.SignalName.EquipmentChanged);
        }
    }
}
