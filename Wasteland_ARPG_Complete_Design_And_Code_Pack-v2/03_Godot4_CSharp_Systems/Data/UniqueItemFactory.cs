using Godot;
using System.Collections.Generic;

namespace WastelandARPG.Data
{
    public enum EquipSlotType { Helmet, Gloves, ChestArmor, Boots, Amulet, MainWeapon }

    public partial class EquipmentItem : Resource
    {
        [Export] public string ItemName { get; set; }
        [Export] public EquipSlotType Slot { get; set; }
        [Export] public Vector2I GridSize { get; set; } = new Vector2I(2, 2);
        [Export] public bool IsUnique { get; set; } = true;
        [Export] public int BonusDamage { get; set; }
        [Export] public int BonusArmor { get; set; }
        [Export] public float BonusCritChance { get; set; }
        [Export] public float BonusMoveSpeed { get; set; }
        [Export] public bool ImmuneToAcid { get; set; }
        [Export] public Godot.Collections.Array<EquipmentTraitResource> Traits { get; set; } = new();
    }

    public static class UniqueItemFactory
    {
        public static List<EquipmentItem> CreateAllUniquePresets()
        {
            return new List<EquipmentItem>
            {
                new EquipmentItem
                {
                    ItemName = "全视者-IV型战术目镜",
                    Slot = EquipSlotType.Helmet,
                    GridSize = new Vector2I(2, 2),
                    BonusArmor = 45,
                    BonusCritChance = 0.12f,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "HELM_WEAKPOINT_SCAN",
                        DisplayDescription = "暴击时锁定敌人弱点（全伤 +35%）并回复 8 点能量",
                        Trigger = TraitTriggerType.OnCrit,
                        Effect = TraitEffectType.WeakpointMark,
                        ProcChance = 1.0f,
                        Cooldown = 0.2f,
                        VfxPrimaryColor = new Color("00e5ff")
                    }}
                },
                new EquipmentItem
                {
                    ItemName = "焦土焊工重型动力拳套",
                    Slot = EquipSlotType.Gloves,
                    GridSize = new Vector2I(2, 2),
                    BonusArmor = 32,
                    BonusDamage = 18,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "GLOVES_THERMITE_3RD",
                        DisplayDescription = "每第 3 次攻击引爆高能热熔冲击波并点燃地面",
                        Trigger = TraitTriggerType.OnHit,
                        Effect = TraitEffectType.ThermiteThirdStrike,
                        ProcChance = 1.0f,
                        Cooldown = 0.1f,
                        VfxPrimaryColor = new Color("ff5500")
                    }}
                },
                new EquipmentItem
                {
                    ItemName = "圣盾-IX型反应堆重甲",
                    Slot = EquipSlotType.ChestArmor,
                    GridSize = new Vector2I(2, 3),
                    BonusArmor = 140,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "CHEST_REACTIVE_EMP",
                        DisplayDescription = "受击时释放高压电磁新星击退并瘫痪周围敌人",
                        Trigger = TraitTriggerType.OnTakeDamage,
                        Effect = TraitEffectType.ReactiveArmorBlast,
                        ProcChance = 1.0f,
                        Cooldown = 1.5f,
                        PowerMultiplier = 1.8f,
                        Radius = 4.5f,
                        VfxPrimaryColor = new Color("00e5ff")
                    }}
                },
                new EquipmentItem
                {
                    ItemName = "深渊行者液压减震战靴",
                    Slot = EquipSlotType.Boots,
                    GridSize = new Vector2I(2, 2),
                    BonusArmor = 38,
                    BonusMoveSpeed = 1.4f,
                    ImmuneToAcid = true,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "BOOTS_ACID_IMMUNE",
                        DisplayDescription = "完全免疫下水道酸液地形伤害，移动速度 +20%",
                        Trigger = TraitTriggerType.PassiveAura,
                        VfxPrimaryColor = new Color("47d91f")
                    }}
                },
                new EquipmentItem
                {
                    ItemName = "旧世遗物·灵魂熔炉核心",
                    Slot = EquipSlotType.Amulet,
                    GridSize = new Vector2I(1, 1),
                    BonusDamage = 22,
                    BonusCritChance = 0.08f,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "AMULET_KILL_DRONE",
                        DisplayDescription = "击杀叠加超频状态，满 3 层召唤微型浮游炮自动射杀敌人",
                        Trigger = TraitTriggerType.OnKill,
                        Effect = TraitEffectType.SummonDroneAmulet,
                        ProcChance = 1.0f,
                        Cooldown = 0.0f,
                        VfxPrimaryColor = new Color("ff9900")
                    }}
                },
                new EquipmentItem
                {
                    ItemName = "特斯拉双管电弧霰弹枪",
                    Slot = EquipSlotType.MainWeapon,
                    GridSize = new Vector2I(2, 4),
                    BonusDamage = 65,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "WEAPON_CHAIN_ARC",
                        DisplayDescription = "命中时分裂出 3 道连锁闪电在附近敌人间跳跃",
                        Trigger = TraitTriggerType.OnHit,
                        Effect = TraitEffectType.ChainLightning,
                        ProcChance = 0.65f,
                        Cooldown = 0.35f,
                        PowerMultiplier = 0.85f,
                        Radius = 6.0f,
                        VfxPrimaryColor = new Color("00e5ff")
                    }}
                }
            };
        }
    }
}
