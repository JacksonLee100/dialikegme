using Godot;
using System.Collections.Generic;

namespace WastelandARPG.Data
{
    public static class LovecraftUniqueItemFactory
    {
        public static List<EquipmentItem> CreateAllMountainsOfMadnessUniques()
        {
            return new List<EquipmentItem>
            {
                new EquipmentItem
                {
                    ItemName = "千眼修格斯视界头盔",
                    Slot = EquipSlotType.Helmet,
                    GridSize = new Vector2I(2, 2),
                    BonusArmor = 48,
                    BonusCritChance = 0.15f,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "HELM_SHOGGOTH_SIGHT",
                        DisplayDescription = "穿透迷雾显示弱点；暴击率 +15%，精神攻击转化为自身能量与生命回复",
                        Trigger = TraitTriggerType.OnCrit,
                        Effect = TraitEffectType.WeakpointMark,
                        ProcChance = 1.0f,
                        Cooldown = 0.2f,
                        VfxPrimaryColor = new Color("b829ff")
                    }}
                },
                new EquipmentItem
                {
                    ItemName = "远古者缠绕触手护手",
                    Slot = EquipSlotType.Gloves,
                    GridSize = new Vector2I(2, 2),
                    BonusArmor = 35,
                    BonusDamage = 24,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "GLOVES_ELDER_TENDRILS",
                        DisplayDescription = "攻击时活体触须自动伸长抽打周围 3.5m 敌人，附加流血并聚怪",
                        Trigger = TraitTriggerType.OnHit,
                        Effect = TraitEffectType.ThermiteThirdStrike,
                        ProcChance = 0.45f,
                        Cooldown = 0.4f,
                        Radius = 3.5f,
                        VfxPrimaryColor = new Color("00f0ff")
                    }}
                },
                new EquipmentItem
                {
                    ItemName = "星骸几丁质寒冰重甲",
                    Slot = EquipSlotType.ChestArmor,
                    GridSize = new Vector2I(2, 3),
                    BonusArmor = 155,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "CHEST_STAR_CHITIN",
                        DisplayDescription = "抵抗南极严寒；受击时释放高频声波与冰晶冲击波击退并冻结周围敌人",
                        Trigger = TraitTriggerType.OnTakeDamage,
                        Effect = TraitEffectType.ReactiveArmorBlast,
                        ProcChance = 1.0f,
                        Cooldown = 1.5f,
                        PowerMultiplier = 1.9f,
                        Radius = 4.5f,
                        VfxPrimaryColor = new Color("00e5ff")
                    }}
                },
                new EquipmentItem
                {
                    ItemName = "深渊吸盘涉水登山靴",
                    Slot = EquipSlotType.Boots,
                    GridSize = new Vector2I(2, 2),
                    BonusArmor = 40,
                    BonusMoveSpeed = 1.5f,
                    ImmuneToAcid = true,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "BOOTS_ABYSSAL_SUCTION",
                        DisplayDescription = "完全免疫修格斯原生质粘液腐蚀与减速，无视冰面打滑",
                        Trigger = TraitTriggerType.PassiveAura,
                        VfxPrimaryColor = new Color("47d91f")
                    }}
                },
                new EquipmentItem
                {
                    ItemName = "星形口器共鸣护身符",
                    Slot = EquipSlotType.Amulet,
                    GridSize = new Vector2I(1, 1),
                    BonusDamage = 26,
                    BonusCritChance = 0.10f,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "AMULET_STAR_MAW_SONIC",
                        DisplayDescription = "每击杀 5 名敌人发出次声波尖啸，震碎 6m 内敌人护甲并造成音爆",
                        Trigger = TraitTriggerType.OnKill,
                        Effect = TraitEffectType.SummonDroneAmulet,
                        ProcChance = 1.0f,
                        Cooldown = 0.0f,
                        Radius = 6.0f,
                        VfxPrimaryColor = new Color("ff9900")
                    }}
                },
                new EquipmentItem
                {
                    ItemName = "活体远古者触须魔导臂",
                    Slot = EquipSlotType.MainWeapon,
                    GridSize = new Vector2I(2, 4),
                    BonusDamage = 72,
                    Traits = new() { new EquipmentTraitResource
                    {
                        TraitId = "WEAPON_GRAFTED_ELDER_LIMB",
                        DisplayDescription = "与主手枪械协同攻击，同步发射 3 道青色生物电弧在敌人间跳跃并吸血",
                        Trigger = TraitTriggerType.OnHit,
                        Effect = TraitEffectType.ChainLightning,
                        ProcChance = 0.75f,
                        Cooldown = 0.3f,
                        PowerMultiplier = 0.9f,
                        Radius = 6.5f,
                        VfxPrimaryColor = new Color("00f0ff")
                    }}
                }
            };
        }
    }
}
