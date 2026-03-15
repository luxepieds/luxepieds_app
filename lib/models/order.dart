class Order {
  final String destinataire;
  final String telephone;
  final String adresse;
  final double prix;
  final String ville;
  final String commentaire;
  final String reference;
  final int qteProduit;
  final String situation;
  final String clientName;
  final String paye; // ✅ الحقل الجديد

  Order({
    required this.destinataire,
    required this.telephone,
    required this.adresse,
    required this.prix,
    required this.ville,
    this.commentaire = '',
    this.reference = '',
    this.qteProduit = 1,
    this.situation = '',
    required this.clientName,
    this.paye = 'Non', // ✅ افتراضي: غير مدفوعة
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    // دالة مساعدة للبحث عن القيم
    String getValue(List<String> keys) {
      for (String key in keys) {
        if (json.containsKey(key)) return json[key]?.toString() ?? '';
        for (String jsonKey in json.keys) {
          if (jsonKey.toLowerCase() == key.toLowerCase()) {
            return json[jsonKey]?.toString() ?? '';
          }
        }
      }
      return '';
    }

    return Order(
      destinataire: getValue(['Destinataire', 'المرسل إليه', 'الاسم']),
      telephone: getValue(['Téléphone', 'الهاتف', 'telephone', 'رقم الهاتف']),
      adresse: getValue(['Adresse', 'العنوان']),
      prix: double.tryParse(getValue(['Prix', 'الثمن', 'prix', 'السعر'])) ?? 0,
      ville: getValue(['Ville', 'المدينة']),
      commentaire: getValue(['Commentaire', 'ملاحظة', 'الملاحظات']),
      reference: getValue(['referance', 'référence', 'reference', 'المرجع']),
      qteProduit: int.tryParse(getValue(['Qte produit', 'qte', 'الكمية'])) ?? 1,
      situation: getValue(['situation', 'Situation', 'الحالة']),
      clientName: getValue(['client_name', 'المسوق', 'اسم المسوق']),
      paye: getValue(['Payé', 'paye', 'مدفوع']) ?? 'Non', // ✅ الحقل الجديد
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'destinataire': destinataire,
      'telephone': telephone,
      'adresse': adresse,
      'prix': prix,
      'ville': ville,
      'commentaire': commentaire,
      'reference': reference,
      'qte': qteProduit,
      'client_name': clientName,
      'action': 'addOrder',
      'paye': paye, // ✅ الحقل الجديد
    };
  }
}