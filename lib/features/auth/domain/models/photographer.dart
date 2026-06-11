class Photographer {
  final String id;
  final String fullName;
  final String studioName;
  final String? phone;
  final String? whatsappNumber;
  final String? logoUrl;
  final String? customSubdomain;
  final DateTime createdAt;

  const Photographer({
    required this.id,
    required this.fullName,
    required this.studioName,
    this.phone,
    this.whatsappNumber,
    this.logoUrl,
    this.customSubdomain,
    required this.createdAt,
  });

  factory Photographer.fromMap(Map<String, dynamic> map) => Photographer(
    id:               map['id'] as String,
    fullName:         map['full_name'] as String,
    studioName:       map['studio_name'] as String,
    phone:            map['phone'] as String?,
    whatsappNumber:   map['whatsapp_number'] as String?,
    logoUrl:          map['logo_url'] as String?,
    customSubdomain:  map['custom_subdomain'] as String?,
    createdAt:        DateTime.parse(map['created_at'] as String),
  );

  Map<String, dynamic> toMap() => {
    'id':               id,
    'full_name':        fullName,
    'studio_name':      studioName,
    'phone':            phone,
    'whatsapp_number':  whatsappNumber,
    'logo_url':         logoUrl,
    'custom_subdomain': customSubdomain,
  };

  Photographer copyWith({
    String? fullName, String? studioName, String? phone,
    String? whatsappNumber, String? logoUrl, String? customSubdomain,
  }) => Photographer(
    id: id,
    fullName:        fullName        ?? this.fullName,
    studioName:      studioName      ?? this.studioName,
    phone:           phone           ?? this.phone,
    whatsappNumber:  whatsappNumber  ?? this.whatsappNumber,
    logoUrl:         logoUrl         ?? this.logoUrl,
    customSubdomain: customSubdomain ?? this.customSubdomain,
    createdAt:       createdAt,
  );
}
