/// 已注册的人脸档案（人脸管理页数据模型）。
///
/// 识别原理：对 ML Kit 检测到的关键点（双眼/鼻/嘴/耳/颊）两两求距离，
/// 再除以眼距做归一化，得到平移缩放无关的几何描述子；注册时存多个样本，
/// 识别时取与样本最接近者（见 FaceService）。
class FaceProfile {
  /// 唯一 id（毫秒时间戳）
  final String id;

  /// 姓名
  String name;

  /// 注册时间（毫秒）
  final int createdAt;

  /// 描述子样本：每个样本是长度 45 的 double? 列表（10 个关键点两两距离 / 眼距），
  /// 缺失关键点处为 null。
  final List<List<double?>> samples;

  /// 头像缩略图（小尺寸 JPEG 的 base64），取首个样本的人脸裁剪
  String? avatarBase64;

  FaceProfile({
    required this.id,
    required this.name,
    required this.createdAt,
    List<List<double?>>? samples,
    this.avatarBase64,
  }) : samples = samples ?? <List<double?>>[];

  int get sampleCount => samples.length;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'createdAt': createdAt,
        'samples': samples,
        'avatarBase64': avatarBase64,
      };

  factory FaceProfile.fromJson(Map<String, dynamic> json) => FaceProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        createdAt: json['createdAt'] as int,
        samples: (json['samples'] as List<dynamic>? ?? const <dynamic>[])
            .map<List<double?>>((dynamic row) =>
                (row as List<dynamic>).map<double?>((dynamic v) {
                  final num? n = v as num?;
                  return n?.toDouble();
                }).toList())
            .toList(),
        avatarBase64: json['avatarBase64'] as String?,
      );
}
