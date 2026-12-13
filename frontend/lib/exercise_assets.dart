class WorkoutCategory {
  const WorkoutCategory({
    required this.focus,
    required this.title,
    required this.subtitle,
    required this.image,
  });

  final String focus;
  final String title;
  final String subtitle;
  final String image;
}

class GuidedMovement {
  const GuidedMovement({
    required this.title,
    required this.instruction,
    required this.image,
    required this.durationSeconds,
  });

  final String title;
  final String instruction;
  final String image;
  final int durationSeconds;
}

const warmupMovements = [
  GuidedMovement(
    title: 'เดินยกเข่าอยู่กับที่',
    instruction: 'เดินเบา ๆ อยู่กับที่และแกว่งแขนตามธรรมชาติ',
    image: 'assets/exercises/warmup/warmup-march-in-place.jpg',
    durationSeconds: 35,
  ),
  GuidedMovement(
    title: 'หมุนแขนเป็นวง',
    instruction: 'หมุนแขนไปด้านหน้า แล้วสลับไปด้านหลังครึ่งเวลา',
    image: 'assets/exercises/warmup/warmup-arm-circles.jpg',
    durationSeconds: 35,
  ),
  GuidedMovement(
    title: 'บิดลำตัวเบา ๆ',
    instruction: 'ยืนมั่นคงแล้วหมุนลำตัวซ้าย–ขวาในระยะที่สบาย',
    image: 'assets/exercises/warmup/warmup-standing-torso-rotation.jpg',
    durationSeconds: 35,
  ),
  GuidedMovement(
    title: 'ย่อเข่าพร้อมยกแขน',
    instruction: 'ย่อตัวตื้น ๆ แล้วเหยียดตัวพร้อมยกแขนขึ้น ไม่ฝืนจนเจ็บ',
    image: 'assets/exercises/warmup/warmup-squat-overhead-reach.jpg',
    durationSeconds: 35,
  ),
];

const cooldownMovements = [
  GuidedMovement(
    title: 'เปิดหน้าอก',
    instruction: 'เปิดอกและผ่อนหัวไหล่ ค้างในระยะที่สบาย',
    image: 'assets/exercises/cooldown/chest-opener.jpg',
    durationSeconds: 30,
  ),
  GuidedMovement(
    title: 'ยืดหัวไหล่ข้ามลำตัว',
    instruction: 'ยืดทีละข้าง สลับข้างเมื่อครบ 15 วินาที',
    image: 'assets/exercises/cooldown/cross-body-shoulder-stretch.jpg',
    durationSeconds: 30,
  ),
  GuidedMovement(
    title: 'ยืดต้นขาด้านหน้า',
    instruction: 'ยืดทีละข้าง สลับข้างเมื่อครบ 15 วินาที และจับพนักหรือผนังช่วยทรงตัวได้',
    image: 'assets/exercises/cooldown/standing-quad-stretch.jpg',
    durationSeconds: 30,
  ),
  GuidedMovement(
    title: 'ยืดต้นขาด้านหลัง',
    instruction: 'พับสะโพกไปด้านหน้าเบา ๆ สลับข้างเมื่อครบ 15 วินาที',
    image: 'assets/exercises/cooldown/seated-hamstring-stretch.jpg',
    durationSeconds: 30,
  ),
  GuidedMovement(
    title: 'ท่าเด็ก',
    instruction: 'นั่งพับตัวไปด้านหน้า หายใจสม่ำเสมอและไม่ฝืน',
    image: 'assets/exercises/cooldown/child’s-pose.jpg',
    durationSeconds: 30,
  ),
];

const workoutCategories = [
  WorkoutCategory(
    focus: 'upper_body',
    title: 'ส่วนบน',
    subtitle: 'แขน · หน้าอก · ไหล่',
    image: 'assets/exercises/menu-arm-chest.jpg',
  ),
  WorkoutCategory(
    focus: 'abs',
    title: 'ส่วนกลาง',
    subtitle: 'หน้าท้อง',
    image: 'assets/exercises/menu-abs.jpg',
  ),
  WorkoutCategory(
    focus: 'legs',
    title: 'ส่วนล่าง',
    subtitle: 'ขา',
    image: 'assets/exercises/menu-leg.jpg',
  ),
  WorkoutCategory(
    focus: 'back',
    title: 'หลัง',
    subtitle: 'ไหล่ด้านหลัง · หลัง',
    image: 'assets/exercises/menu-back.jpg',
  ),
  WorkoutCategory(
    focus: 'full_body',
    title: 'Full Body',
    subtitle: 'ฝึกทั่วร่างกาย',
    image: 'assets/exercises/menu-fullbody.jpg',
  ),
];

const exerciseImageAssets = <String, String>{
  'bicycle-crunch': 'assets/exercises/abs/bicycle-crunch.jpg',
  'crunches': 'assets/exercises/abs/crunches.jpg',
  'dead-bug': 'assets/exercises/abs/dead-bug.jpg',
  'leg-raises': 'assets/exercises/abs/leg-raises.jpg',
  'mountain-climbers': 'assets/exercises/abs/mountain-climbers.jpg',
  'plank': 'assets/exercises/abs/plank.jpg',
  'arm-circles': 'assets/exercises/arm/arm-circles.jpg',
  'close-grip-push-ups': 'assets/exercises/arm/close-grip-push-ups.jpg',
  'pike-push-ups': 'assets/exercises/arm/pike-push-ups.jpg',
  'plank-up-downs': 'assets/exercises/arm/plank-up-downs.jpg',
  'triceps-dips': 'assets/exercises/arm/triceps-dips.jpg',
  'wall-push-ups': 'assets/exercises/arm/wall-push-ups.jpg',
  'bird-dog': 'assets/exercises/back/bird-dog.jpg',
  'cobra-stretch': 'assets/exercises/back/cobra-stretch.jpg',
  'pike-hold': 'assets/exercises/back/pike-hold.jpg',
  'reverse-snow-angels': 'assets/exercises/back/reverse-snow-angels.jpg',
  'superman': 'assets/exercises/back/superman.jpg',
  'swimmers': 'assets/exercises/back/swimmers.jpg',
  'diamond-push-ups': 'assets/exercises/chest/diamond-push-ups.jpg',
  'incline-push-ups': 'assets/exercises/chest/incline-push-ups.jpg',
  'knee-push-ups': 'assets/exercises/chest/knee-push-ups.jpg',
  'push-ups': 'assets/exercises/chest/push-ups.jpg',
  'shoulder-taps': 'assets/exercises/chest/shoulder-taps.jpg',
  'wide-push-ups': 'assets/exercises/chest/wide-push-ups.jpg',
  'calf-raises': 'assets/exercises/leg/calf-raises.jpg',
  'glute-bridges': 'assets/exercises/leg/glute-bridges.jpg',
  'reverse-lunges': 'assets/exercises/leg/reverse-lunges.jpg',
  'squats': 'assets/exercises/leg/squats.jpg',
  'sumo-squats': 'assets/exercises/leg/sumo-squats.jpg',
  'wall-sit': 'assets/exercises/leg/wall-sit.jpg',
  'recovery-stretch': 'assets/exercises/recovery/recovery-stretch.jpg',
};

const legacyWorkoutFocusLabels = <String, String>{
  'arms': 'แขน',
  'chest': 'หน้าอก',
  'shoulder_back': 'ไหล่และหลัง',
};

String workoutFocusLabel(String focus) {
  for (final category in workoutCategories) {
    if (category.focus == focus) return category.title;
  }
  return legacyWorkoutFocusLabels[focus] ?? focus;
}

String workoutDifficultyLabel(String difficulty) => switch (difficulty) {
  'beginner' => 'เริ่มฝึก',
  'intermediate' => 'ปานกลาง',
  'advanced' => 'ขั้นสูง',
  _ => difficulty,
};
