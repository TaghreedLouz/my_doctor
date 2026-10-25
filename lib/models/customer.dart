class Customer {
  final dynamic id;
  final String name;
  final String email;
  final String phone;
  final String avatar;
  final dynamic reliability;

  const Customer({this.id, this.name = '', this.email = '', this.phone = '', this.avatar = '', this.reliability});

  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
    id: j['id'],
    name: '${j['name'] ?? ''}',
    email: '${j['email'] ?? ''}',
    phone: '${j['phone'] ?? ''}',
    avatar: '${j['avatar'] ?? j['avatar_url'] ?? ''}',
    reliability: j['reliability'] ?? j['reliability_score'],
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'email': email, 'phone': phone, 'avatar': avatar,
    if (reliability != null) 'reliability': reliability,
  };
}
