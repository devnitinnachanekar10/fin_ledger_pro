class AppTranslations {
  static String get(String key, String lang) {
    Map<String, Map<String, String>> values = {
      'English': {
        'reports': 'Business Reports',
        'income_analysis': 'Income vs Udhaari Analysis',
        'download_pdf': 'Download Full Ledger Report',
        'profile': 'Business Profile',
        'shop_name': 'Shop Name',
        'save_changes': 'Save Changes',
        'transaction': 'Transactions',
        'add_entry': 'Add New Entry',
      },
      'Marathi': {
        'reports': 'व्यवसाय अहवाल',
        'income_analysis': 'उत्पन्न विरुद्ध उधारी विश्लेषण',
        'download_pdf': 'पूर्ण लेजर रिपोर्ट डाउनलोड करा',
        'profile': 'व्यवसाय माहिती',
        'shop_name': 'दुकानाचे नाव',
        'save_changes': 'बदल जतन करा',
        'transaction': 'व्यवहार',
        'add_entry': 'नवीन नोंद करा',
      },
      'Hindi': {
        'reports': 'व्यापार रिपोर्ट',
        'income_analysis': 'आय बनाम उधारी विश्लेषण',
        'download_pdf': 'पूर्ण लेजर रिपोर्ट डाउनलोड करें',
        'profile': 'व्यापार प्रोफाइल',
        'shop_name': 'दुकान का नाम',
        'save_changes': 'बदल सुरक्षित करें',
        'transaction': 'लेन-देन',
        'add_entry': 'नई एंट्री जोड़ें',
      }
    };
    return values[lang]?[key] ?? key;
  }
}