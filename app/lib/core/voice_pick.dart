/// Higher is more natural; negative means the wrong language.
int voiceScore(String name, String voiceLang, bool local, String prefix) {
  final l = voiceLang.toLowerCase().replaceAll('_', '-');
  if (!l.startsWith(prefix)) return -1;
  final n = name.toLowerCase();
  var score = 0;
  if (l == '$prefix-in') score += 4;
  if (RegExp(r'natural|neural|premium|enhanced|wavenet|online').hasMatch(n)) score += 6;
  if (n.contains('google')) score += 5;
  if (!local) score += 2;
  if (RegExp(r'compact|espeak|robot').hasMatch(n)) score -= 3;
  return score;
}
