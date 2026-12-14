using Godot;

namespace WastelandARPG.Data
{
    public enum TraitTriggerType { OnHit, OnCrit, OnKill, OnTakeDamage, PassiveAura }
    public enum TraitEffectType
    {
        EmpNova, ChainLightning, ToxicCloudOnKill, MultishotSplit,
        ReactiveArmorBlast, WeakpointMark, ThermiteThirdStrike,
        HydraulicShockwave, SummonDroneAmulet
    }

    [GlobalClass]
    public partial class EquipmentTraitResource : Resource
    {
        [Export] public string TraitId { get; set; } = "ON_HIT_EMP_NOVA";
        [Export] public string DisplayDescription { get; set; } = "击中时有 25% 概率释放高能 EMP 冲击波";
        [Export] public TraitTriggerType Trigger { get; set; } = TraitTriggerType.OnHit;
        [Export] public TraitEffectType Effect { get; set; } = TraitEffectType.EmpNova;
        [Export(PropertyHint.Range, "0.0,1.0,0.01")] public float ProcChance { get; set; } = 0.25f;
        [Export] public float Cooldown { get; set; } = 1.2f;
        [Export] public float PowerMultiplier { get; set; } = 1.5f;
        [Export] public float Radius { get; set; } = 4.5f;
        [Export] public Color VfxPrimaryColor { get; set; } = new Color("00e5ff");
    }
}
