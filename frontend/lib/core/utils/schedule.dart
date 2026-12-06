const scheduleDays = ['Hari ini', 'Besok', 'Lusa'];
const scheduleSlots = ['09.00', '11.00', '13.00', '15.00', '17.00'];

bool slotDisabled(int dayIndex, int slotIndex) => dayIndex == 0 && slotIndex < 2;

String scheduleText(int dayIndex, int slotIndex) {
  final day = scheduleDays[dayIndex.clamp(0, scheduleDays.length - 1)];
  final slot = scheduleSlots[slotIndex.clamp(0, scheduleSlots.length - 1)];
  return '$day, $slot';
}
