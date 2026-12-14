using Godot;

namespace WastelandARPG.Entities
{
    public partial class LimbGraftController : Node
    {
        [Export] public Skeleton3D CharacterSkeleton { get; set; }
        [Export] public Node3D MainWeaponSocket { get; set; }
        [Export] public Node3D GraftedLimbSocket { get; set; }

        [ExportGroup("Default Bone Names (Mixamo / AccuRIG)")]
        [Export] public string LeftForearmBoneName { get; set; } = "LeftForeArm";
        [Export] public string LeftHandBoneName { get; set; } = "LeftHand";

        private int _leftForearmIdx = -1;
        private int _leftHandIdx = -1;
        private Node3D _currentMainWeaponMesh;
        private Node3D _currentGraftedLimbMesh;

        public override void _Ready()
        {
            if (CharacterSkeleton != null)
            {
                _leftForearmIdx = CharacterSkeleton.FindBone(LeftForearmBoneName);
                _leftHandIdx = CharacterSkeleton.FindBone(LeftHandBoneName);
            }
        }

        public void EquipMainWeaponMesh(PackedScene weaponScene)
        {
            ClearSocket(_currentMainWeaponMesh);
            if (weaponScene == null || MainWeaponSocket == null) return;

            _currentMainWeaponMesh = weaponScene.Instantiate<Node3D>();
            MainWeaponSocket.AddChild(_currentMainWeaponMesh);
            _currentMainWeaponMesh.Position = Vector3.Zero;
            _currentMainWeaponMesh.Rotation = Vector3.Zero;
        }

        public void GraftAlienLimb(PackedScene alienLimbScene, Color bioGlowColor)
        {
            ClearSocket(_currentGraftedLimbMesh);

            if (alienLimbScene == null)
            {
                SetHumanLeftArmVisible(true);
                return;
            }

            SetHumanLeftArmVisible(false);

            _currentGraftedLimbMesh = alienLimbScene.Instantiate<Node3D>();
            GraftedLimbSocket.AddChild(_currentGraftedLimbMesh);
            _currentGraftedLimbMesh.Position = Vector3.Zero;
            _currentGraftedLimbMesh.Rotation = Vector3.Zero;

            var pulseScript = new GraftedLimbAnimator
            {
                GlowColor = bioGlowColor
            };
            _currentGraftedLimbMesh.AddChild(pulseScript);
        }

        public void TriggerGraftedLimbAttack()
        {
            if (!IsInstanceValid(_currentGraftedLimbMesh)) return;
            foreach (Node child in _currentGraftedLimbMesh.GetChildren())
            {
                if (child is GraftedLimbAnimator anim)
                {
                    anim.TriggerWhipAttack();
                    break;
                }
            }
        }

        private void SetHumanLeftArmVisible(bool visible)
        {
            if (CharacterSkeleton == null || _leftForearmIdx < 0) return;

            Vector3 targetScale = visible ? Vector3.One : new Vector3(0.001f, 0.001f, 0.001f);
            CharacterSkeleton.SetBonePoseScale(_leftForearmIdx, targetScale);
            if (_leftHandIdx >= 0)
            {
                CharacterSkeleton.SetBonePoseScale(_leftHandIdx, targetScale);
            }
        }

        private void ClearSocket(Node3D currentNode)
        {
            if (IsInstanceValid(currentNode))
            {
                currentNode.QueueFree();
            }
        }
    }

    public partial class GraftedLimbAnimator : Node
    {
        public Color GlowColor { get; set; } = new Color("00f0ff");
        private Node3D _parentMesh;
        private OmniLight3D _bioLight;
        private float _timeAccumulator = 0f;
        private float _whipAttackTimer = 0f;

        public override void _Ready()
        {
            _parentMesh = GetParent<Node3D>();

            _bioLight = new OmniLight3D
            {
                LightColor = GlowColor,
                LightEnergy = 1.6f,
                OmniRange = 3.5f,
                Position = new Vector3(0, 0, -0.5f)
            };
            _parentMesh.AddChild(_bioLight);
        }

        public override void _Process(double delta)
        {
            if (!IsInstanceValid(_parentMesh)) return;

            float dt = (float)delta;
            _timeAccumulator += dt;

            float pulse = Mathf.Sin(_timeAccumulator * 4.5f) * 0.04f;
            _parentMesh.Scale = Vector3.One + new Vector3(pulse, pulse, -pulse * 0.5f);
            _bioLight.LightEnergy = 1.4f + Mathf.Sin(_timeAccumulator * 6.0f) * 0.5f;

            if (_whipAttackTimer > 0f)
            {
                _whipAttackTimer -= dt;
                float whipCurve = Mathf.Sin((1.0f - (_whipAttackTimer / 0.25f)) * Mathf.Pi);
                _parentMesh.Scale = new Vector3(1.0f, 1.0f, 1.0f + whipCurve * 0.65f);
                _parentMesh.RotationDegrees = new Vector3(0, whipCurve * -25f, 0);
            }
            else
            {
                _parentMesh.RotationDegrees = _parentMesh.RotationDegrees.Lerp(Vector3.Zero, dt * 12f);
            }
        }

        public void TriggerWhipAttack()
        {
            _whipAttackTimer = 0.25f;
        }
    }
}
