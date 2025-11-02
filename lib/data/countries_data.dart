/// Comprehensive list of all countries with their dial codes and flags
/// This data is used for phone number authentication
class CountryData {
  final String code;
  final String name;
  final String flag;
  final String isoCode;

  const CountryData({
    required this.code,
    required this.name,
    required this.flag,
    required this.isoCode,
  });
}

/// All countries in the world with their phone codes
final List<CountryData> allCountries = [
  // A
  CountryData(code: '+93', name: 'Afghanistan', flag: '🇦🇫', isoCode: 'AF'),
  CountryData(code: '+355', name: 'Albania', flag: '🇦🇱', isoCode: 'AL'),
  CountryData(code: '+213', name: 'Algeria', flag: '🇩🇿', isoCode: 'DZ'),
  CountryData(
      code: '+1-684', name: 'American Samoa', flag: '🇦🇸', isoCode: 'AS'),
  CountryData(code: '+376', name: 'Andorra', flag: '🇦🇩', isoCode: 'AD'),
  CountryData(code: '+244', name: 'Angola', flag: '🇦🇴', isoCode: 'AO'),
  CountryData(code: '+1-264', name: 'Anguilla', flag: '🇦🇮', isoCode: 'AI'),
  CountryData(
      code: '+1-268', name: 'Antigua and Barbuda', flag: '🇦🇬', isoCode: 'AG'),
  CountryData(code: '+54', name: 'Argentina', flag: '🇦🇷', isoCode: 'AR'),
  CountryData(code: '+374', name: 'Armenia', flag: '🇦🇲', isoCode: 'AM'),
  CountryData(code: '+297', name: 'Aruba', flag: '🇦🇼', isoCode: 'AW'),
  CountryData(code: '+61', name: 'Australia', flag: '🇦🇺', isoCode: 'AU'),
  CountryData(code: '+43', name: 'Austria', flag: '🇦🇹', isoCode: 'AT'),
  CountryData(code: '+994', name: 'Azerbaijan', flag: '🇦🇿', isoCode: 'AZ'),

  // B
  CountryData(code: '+1-242', name: 'Bahamas', flag: '🇧🇸', isoCode: 'BS'),
  CountryData(code: '+973', name: 'Bahrain', flag: '🇧🇭', isoCode: 'BH'),
  CountryData(code: '+880', name: 'Bangladesh', flag: '🇧🇩', isoCode: 'BD'),
  CountryData(code: '+1-246', name: 'Barbados', flag: '🇧🇧', isoCode: 'BB'),
  CountryData(code: '+375', name: 'Belarus', flag: '🇧🇾', isoCode: 'BY'),
  CountryData(code: '+32', name: 'Belgium', flag: '🇧🇪', isoCode: 'BE'),
  CountryData(code: '+501', name: 'Belize', flag: '🇧🇿', isoCode: 'BZ'),
  CountryData(code: '+229', name: 'Benin', flag: '🇧🇯', isoCode: 'BJ'),
  CountryData(code: '+1-441', name: 'Bermuda', flag: '🇧🇲', isoCode: 'BM'),
  CountryData(code: '+975', name: 'Bhutan', flag: '🇧🇹', isoCode: 'BT'),
  CountryData(code: '+591', name: 'Bolivia', flag: '🇧🇴', isoCode: 'BO'),
  CountryData(
      code: '+387',
      name: 'Bosnia and Herzegovina',
      flag: '🇧🇦',
      isoCode: 'BA'),
  CountryData(code: '+267', name: 'Botswana', flag: '🇧🇼', isoCode: 'BW'),
  CountryData(code: '+55', name: 'Brazil', flag: '🇧🇷', isoCode: 'BR'),
  CountryData(code: '+673', name: 'Brunei', flag: '🇧🇳', isoCode: 'BN'),
  CountryData(code: '+359', name: 'Bulgaria', flag: '🇧🇬', isoCode: 'BG'),
  CountryData(code: '+226', name: 'Burkina Faso', flag: '🇧🇫', isoCode: 'BF'),
  CountryData(code: '+257', name: 'Burundi', flag: '🇧🇮', isoCode: 'BI'),

  // C
  CountryData(code: '+855', name: 'Cambodia', flag: '🇰🇭', isoCode: 'KH'),
  CountryData(code: '+237', name: 'Cameroon', flag: '🇨🇲', isoCode: 'CM'),
  CountryData(code: '+1', name: 'Canada', flag: '🇨🇦', isoCode: 'CA'),
  CountryData(code: '+238', name: 'Cape Verde', flag: '🇨🇻', isoCode: 'CV'),
  CountryData(
      code: '+1-345', name: 'Cayman Islands', flag: '🇰🇾', isoCode: 'KY'),
  CountryData(
      code: '+236',
      name: 'Central African Republic',
      flag: '🇨🇫',
      isoCode: 'CF'),
  CountryData(code: '+235', name: 'Chad', flag: '🇹🇩', isoCode: 'TD'),
  CountryData(code: '+56', name: 'Chile', flag: '🇨🇱', isoCode: 'CL'),
  CountryData(code: '+86', name: 'China', flag: '🇨🇳', isoCode: 'CN'),
  CountryData(code: '+57', name: 'Colombia', flag: '🇨🇴', isoCode: 'CO'),
  CountryData(code: '+269', name: 'Comoros', flag: '🇰🇲', isoCode: 'KM'),
  CountryData(code: '+242', name: 'Congo', flag: '🇨🇬', isoCode: 'CG'),
  CountryData(code: '+243', name: 'Congo (DRC)', flag: '🇨🇩', isoCode: 'CD'),
  CountryData(code: '+682', name: 'Cook Islands', flag: '🇨🇰', isoCode: 'CK'),
  CountryData(code: '+506', name: 'Costa Rica', flag: '🇨🇷', isoCode: 'CR'),
  CountryData(
      code: '+225', name: 'Côte d\'Ivoire', flag: '🇨🇮', isoCode: 'CI'),
  CountryData(code: '+385', name: 'Croatia', flag: '🇭🇷', isoCode: 'HR'),
  CountryData(code: '+53', name: 'Cuba', flag: '🇨🇺', isoCode: 'CU'),
  CountryData(code: '+357', name: 'Cyprus', flag: '🇨🇾', isoCode: 'CY'),
  CountryData(
      code: '+420', name: 'Czech Republic', flag: '🇨🇿', isoCode: 'CZ'),

  // D
  CountryData(code: '+45', name: 'Denmark', flag: '🇩🇰', isoCode: 'DK'),
  CountryData(code: '+253', name: 'Djibouti', flag: '🇩🇯', isoCode: 'DJ'),
  CountryData(code: '+1-767', name: 'Dominica', flag: '🇩🇲', isoCode: 'DM'),
  CountryData(
      code: '+1-809', name: 'Dominican Republic', flag: '🇩🇴', isoCode: 'DO'),

  // E
  CountryData(code: '+593', name: 'Ecuador', flag: '🇪🇨', isoCode: 'EC'),
  CountryData(code: '+20', name: 'Egypt', flag: '🇪🇬', isoCode: 'EG'),
  CountryData(code: '+503', name: 'El Salvador', flag: '🇸🇻', isoCode: 'SV'),
  CountryData(
      code: '+240', name: 'Equatorial Guinea', flag: '🇬🇶', isoCode: 'GQ'),
  CountryData(code: '+291', name: 'Eritrea', flag: '🇪🇷', isoCode: 'ER'),
  CountryData(code: '+372', name: 'Estonia', flag: '🇪🇪', isoCode: 'EE'),
  CountryData(code: '+251', name: 'Ethiopia', flag: '🇪🇹', isoCode: 'ET'),

  // F
  CountryData(
      code: '+500', name: 'Falkland Islands', flag: '🇫🇰', isoCode: 'FK'),
  CountryData(code: '+298', name: 'Faroe Islands', flag: '🇫🇴', isoCode: 'FO'),
  CountryData(code: '+679', name: 'Fiji', flag: '🇫🇯', isoCode: 'FJ'),
  CountryData(code: '+358', name: 'Finland', flag: '🇫🇮', isoCode: 'FI'),
  CountryData(code: '+33', name: 'France', flag: '🇫🇷', isoCode: 'FR'),
  CountryData(code: '+594', name: 'French Guiana', flag: '🇬🇫', isoCode: 'GF'),
  CountryData(
      code: '+689', name: 'French Polynesia', flag: '🇵🇫', isoCode: 'PF'),

  // G
  CountryData(code: '+241', name: 'Gabon', flag: '🇬🇦', isoCode: 'GA'),
  CountryData(code: '+220', name: 'Gambia', flag: '🇬🇲', isoCode: 'GM'),
  CountryData(code: '+995', name: 'Georgia', flag: '🇬🇪', isoCode: 'GE'),
  CountryData(code: '+49', name: 'Germany', flag: '🇩🇪', isoCode: 'DE'),
  CountryData(code: '+233', name: 'Ghana', flag: '🇬🇭', isoCode: 'GH'),
  CountryData(code: '+350', name: 'Gibraltar', flag: '🇬🇮', isoCode: 'GI'),
  CountryData(code: '+30', name: 'Greece', flag: '🇬🇷', isoCode: 'GR'),
  CountryData(code: '+299', name: 'Greenland', flag: '🇬🇱', isoCode: 'GL'),
  CountryData(code: '+1-473', name: 'Grenada', flag: '🇬🇩', isoCode: 'GD'),
  CountryData(code: '+590', name: 'Guadeloupe', flag: '🇬🇵', isoCode: 'GP'),
  CountryData(code: '+1-671', name: 'Guam', flag: '🇬🇺', isoCode: 'GU'),
  CountryData(code: '+502', name: 'Guatemala', flag: '🇬🇹', isoCode: 'GT'),
  CountryData(code: '+224', name: 'Guinea', flag: '🇬🇳', isoCode: 'GN'),
  CountryData(code: '+245', name: 'Guinea-Bissau', flag: '🇬🇼', isoCode: 'GW'),
  CountryData(code: '+592', name: 'Guyana', flag: '🇬🇾', isoCode: 'GY'),

  // H
  CountryData(code: '+509', name: 'Haiti', flag: '🇭🇹', isoCode: 'HT'),
  CountryData(code: '+504', name: 'Honduras', flag: '🇭🇳', isoCode: 'HN'),
  CountryData(code: '+852', name: 'Hong Kong', flag: '🇭🇰', isoCode: 'HK'),
  CountryData(code: '+36', name: 'Hungary', flag: '🇭🇺', isoCode: 'HU'),

  // I
  CountryData(code: '+354', name: 'Iceland', flag: '🇮🇸', isoCode: 'IS'),
  CountryData(code: '+91', name: 'India', flag: '🇮🇳', isoCode: 'IN'),
  CountryData(code: '+62', name: 'Indonesia', flag: '🇮🇩', isoCode: 'ID'),
  CountryData(code: '+98', name: 'Iran', flag: '🇮🇷', isoCode: 'IR'),
  CountryData(code: '+964', name: 'Iraq', flag: '🇮🇶', isoCode: 'IQ'),
  CountryData(code: '+353', name: 'Ireland', flag: '🇮🇪', isoCode: 'IE'),
  CountryData(code: '+972', name: 'Israel', flag: '🇮🇱', isoCode: 'IL'),
  CountryData(code: '+39', name: 'Italy', flag: '🇮🇹', isoCode: 'IT'),

  // J
  CountryData(code: '+1-876', name: 'Jamaica', flag: '🇯🇲', isoCode: 'JM'),
  CountryData(code: '+81', name: 'Japan', flag: '🇯🇵', isoCode: 'JP'),
  CountryData(code: '+962', name: 'Jordan', flag: '🇯🇴', isoCode: 'JO'),

  // K
  CountryData(code: '+7', name: 'Kazakhstan', flag: '🇰🇿', isoCode: 'KZ'),
  CountryData(code: '+254', name: 'Kenya', flag: '🇰🇪', isoCode: 'KE'),
  CountryData(code: '+686', name: 'Kiribati', flag: '🇰🇮', isoCode: 'KI'),
  CountryData(code: '+850', name: 'Korea (North)', flag: '🇰🇵', isoCode: 'KP'),
  CountryData(code: '+82', name: 'Korea (South)', flag: '🇰🇷', isoCode: 'KR'),
  CountryData(code: '+965', name: 'Kuwait', flag: '🇰🇼', isoCode: 'KW'),
  CountryData(code: '+996', name: 'Kyrgyzstan', flag: '🇰🇬', isoCode: 'KG'),

  // L
  CountryData(code: '+856', name: 'Laos', flag: '🇱🇦', isoCode: 'LA'),
  CountryData(code: '+371', name: 'Latvia', flag: '🇱🇻', isoCode: 'LV'),
  CountryData(code: '+961', name: 'Lebanon', flag: '🇱🇧', isoCode: 'LB'),
  CountryData(code: '+266', name: 'Lesotho', flag: '🇱🇸', isoCode: 'LS'),
  CountryData(code: '+231', name: 'Liberia', flag: '🇱🇷', isoCode: 'LR'),
  CountryData(code: '+218', name: 'Libya', flag: '🇱🇾', isoCode: 'LY'),
  CountryData(code: '+423', name: 'Liechtenstein', flag: '🇱🇮', isoCode: 'LI'),
  CountryData(code: '+370', name: 'Lithuania', flag: '🇱🇹', isoCode: 'LT'),
  CountryData(code: '+352', name: 'Luxembourg', flag: '🇱🇺', isoCode: 'LU'),

  // M
  CountryData(code: '+853', name: 'Macau', flag: '🇲🇴', isoCode: 'MO'),
  CountryData(code: '+389', name: 'Macedonia', flag: '🇲🇰', isoCode: 'MK'),
  CountryData(code: '+261', name: 'Madagascar', flag: '🇲🇬', isoCode: 'MG'),
  CountryData(code: '+265', name: 'Malawi', flag: '🇲🇼', isoCode: 'MW'),
  CountryData(code: '+60', name: 'Malaysia', flag: '🇲🇾', isoCode: 'MY'),
  CountryData(code: '+960', name: 'Maldives', flag: '🇲🇻', isoCode: 'MV'),
  CountryData(code: '+223', name: 'Mali', flag: '🇲🇱', isoCode: 'ML'),
  CountryData(code: '+356', name: 'Malta', flag: '🇲🇹', isoCode: 'MT'),
  CountryData(
      code: '+692', name: 'Marshall Islands', flag: '🇲🇭', isoCode: 'MH'),
  CountryData(code: '+596', name: 'Martinique', flag: '🇲🇶', isoCode: 'MQ'),
  CountryData(code: '+222', name: 'Mauritania', flag: '🇲🇷', isoCode: 'MR'),
  CountryData(code: '+230', name: 'Mauritius', flag: '🇲🇺', isoCode: 'MU'),
  CountryData(code: '+52', name: 'Mexico', flag: '🇲🇽', isoCode: 'MX'),
  CountryData(code: '+691', name: 'Micronesia', flag: '🇫🇲', isoCode: 'FM'),
  CountryData(code: '+373', name: 'Moldova', flag: '🇲🇩', isoCode: 'MD'),
  CountryData(code: '+377', name: 'Monaco', flag: '🇲🇨', isoCode: 'MC'),
  CountryData(code: '+976', name: 'Mongolia', flag: '🇲🇳', isoCode: 'MN'),
  CountryData(code: '+382', name: 'Montenegro', flag: '🇲🇪', isoCode: 'ME'),
  CountryData(code: '+1-664', name: 'Montserrat', flag: '🇲🇸', isoCode: 'MS'),
  CountryData(code: '+212', name: 'Morocco', flag: '🇲🇦', isoCode: 'MA'),
  CountryData(code: '+258', name: 'Mozambique', flag: '🇲🇿', isoCode: 'MZ'),
  CountryData(code: '+95', name: 'Myanmar', flag: '🇲🇲', isoCode: 'MM'),

  // N
  CountryData(code: '+264', name: 'Namibia', flag: '🇳🇦', isoCode: 'NA'),
  CountryData(code: '+674', name: 'Nauru', flag: '🇳🇷', isoCode: 'NR'),
  CountryData(code: '+977', name: 'Nepal', flag: '🇳🇵', isoCode: 'NP'),
  CountryData(code: '+31', name: 'Netherlands', flag: '🇳🇱', isoCode: 'NL'),
  CountryData(code: '+687', name: 'New Caledonia', flag: '🇳🇨', isoCode: 'NC'),
  CountryData(code: '+64', name: 'New Zealand', flag: '🇳🇿', isoCode: 'NZ'),
  CountryData(code: '+505', name: 'Nicaragua', flag: '🇳🇮', isoCode: 'NI'),
  CountryData(code: '+227', name: 'Niger', flag: '🇳🇪', isoCode: 'NE'),
  CountryData(code: '+234', name: 'Nigeria', flag: '🇳🇬', isoCode: 'NG'),
  CountryData(code: '+683', name: 'Niue', flag: '🇳🇺', isoCode: 'NU'),
  CountryData(
      code: '+672', name: 'Norfolk Island', flag: '🇳🇫', isoCode: 'NF'),
  CountryData(
      code: '+1-670',
      name: 'Northern Mariana Islands',
      flag: '🇲🇵',
      isoCode: 'MP'),
  CountryData(code: '+47', name: 'Norway', flag: '🇳🇴', isoCode: 'NO'),

  // O
  CountryData(code: '+968', name: 'Oman', flag: '🇴🇲', isoCode: 'OM'),

  // P
  CountryData(code: '+92', name: 'Pakistan', flag: '🇵🇰', isoCode: 'PK'),
  CountryData(code: '+680', name: 'Palau', flag: '🇵🇼', isoCode: 'PW'),
  CountryData(code: '+970', name: 'Palestine', flag: '🇵🇸', isoCode: 'PS'),
  CountryData(code: '+507', name: 'Panama', flag: '🇵🇦', isoCode: 'PA'),
  CountryData(
      code: '+675', name: 'Papua New Guinea', flag: '🇵🇬', isoCode: 'PG'),
  CountryData(code: '+595', name: 'Paraguay', flag: '🇵🇾', isoCode: 'PY'),
  CountryData(code: '+51', name: 'Peru', flag: '🇵🇪', isoCode: 'PE'),
  CountryData(code: '+63', name: 'Philippines', flag: '🇵🇭', isoCode: 'PH'),
  CountryData(code: '+48', name: 'Poland', flag: '🇵🇱', isoCode: 'PL'),
  CountryData(code: '+351', name: 'Portugal', flag: '🇵🇹', isoCode: 'PT'),
  CountryData(code: '+1-787', name: 'Puerto Rico', flag: '🇵🇷', isoCode: 'PR'),

  // Q
  CountryData(code: '+974', name: 'Qatar', flag: '🇶🇦', isoCode: 'QA'),

  // R
  CountryData(code: '+262', name: 'Réunion', flag: '🇷🇪', isoCode: 'RE'),
  CountryData(code: '+40', name: 'Romania', flag: '🇷🇴', isoCode: 'RO'),
  CountryData(code: '+7', name: 'Russia', flag: '🇷🇺', isoCode: 'RU'),
  CountryData(code: '+250', name: 'Rwanda', flag: '🇷🇼', isoCode: 'RW'),

  // S
  CountryData(code: '+290', name: 'Saint Helena', flag: '🇸🇭', isoCode: 'SH'),
  CountryData(
      code: '+1-869',
      name: 'Saint Kitts and Nevis',
      flag: '🇰🇳',
      isoCode: 'KN'),
  CountryData(code: '+1-758', name: 'Saint Lucia', flag: '🇱🇨', isoCode: 'LC'),
  CountryData(
      code: '+508',
      name: 'Saint Pierre and Miquelon',
      flag: '🇵🇲',
      isoCode: 'PM'),
  CountryData(
      code: '+1-784',
      name: 'Saint Vincent and the Grenadines',
      flag: '🇻🇨',
      isoCode: 'VC'),
  CountryData(code: '+685', name: 'Samoa', flag: '🇼🇸', isoCode: 'WS'),
  CountryData(code: '+378', name: 'San Marino', flag: '🇸🇲', isoCode: 'SM'),
  CountryData(
      code: '+239', name: 'São Tomé and Príncipe', flag: '🇸🇹', isoCode: 'ST'),
  CountryData(code: '+966', name: 'Saudi Arabia', flag: '🇸🇦', isoCode: 'SA'),
  CountryData(code: '+221', name: 'Senegal', flag: '🇸🇳', isoCode: 'SN'),
  CountryData(code: '+381', name: 'Serbia', flag: '🇷🇸', isoCode: 'RS'),
  CountryData(code: '+248', name: 'Seychelles', flag: '🇸🇨', isoCode: 'SC'),
  CountryData(code: '+232', name: 'Sierra Leone', flag: '🇸🇱', isoCode: 'SL'),
  CountryData(code: '+65', name: 'Singapore', flag: '🇸🇬', isoCode: 'SG'),
  CountryData(code: '+421', name: 'Slovakia', flag: '🇸🇰', isoCode: 'SK'),
  CountryData(code: '+386', name: 'Slovenia', flag: '🇸🇮', isoCode: 'SI'),
  CountryData(
      code: '+677', name: 'Solomon Islands', flag: '🇸🇧', isoCode: 'SB'),
  CountryData(code: '+252', name: 'Somalia', flag: '🇸🇴', isoCode: 'SO'),
  CountryData(code: '+27', name: 'South Africa', flag: '🇿🇦', isoCode: 'ZA'),
  CountryData(code: '+211', name: 'South Sudan', flag: '🇸🇸', isoCode: 'SS'),
  CountryData(code: '+34', name: 'Spain', flag: '🇪🇸', isoCode: 'ES'),
  CountryData(code: '+94', name: 'Sri Lanka', flag: '🇱🇰', isoCode: 'LK'),
  CountryData(code: '+249', name: 'Sudan', flag: '🇸🇩', isoCode: 'SD'),
  CountryData(code: '+597', name: 'Suriname', flag: '🇸🇷', isoCode: 'SR'),
  CountryData(code: '+268', name: 'Swaziland', flag: '🇸🇿', isoCode: 'SZ'),
  CountryData(code: '+46', name: 'Sweden', flag: '🇸🇪', isoCode: 'SE'),
  CountryData(code: '+41', name: 'Switzerland', flag: '🇨🇭', isoCode: 'CH'),
  CountryData(code: '+963', name: 'Syria', flag: '🇸🇾', isoCode: 'SY'),

  // T
  CountryData(code: '+886', name: 'Taiwan', flag: '🇹🇼', isoCode: 'TW'),
  CountryData(code: '+992', name: 'Tajikistan', flag: '🇹🇯', isoCode: 'TJ'),
  CountryData(code: '+255', name: 'Tanzania', flag: '🇹🇿', isoCode: 'TZ'),
  CountryData(code: '+66', name: 'Thailand', flag: '🇹🇭', isoCode: 'TH'),
  CountryData(code: '+670', name: 'Timor-Leste', flag: '🇹🇱', isoCode: 'TL'),
  CountryData(code: '+228', name: 'Togo', flag: '🇹🇬', isoCode: 'TG'),
  CountryData(code: '+690', name: 'Tokelau', flag: '🇹🇰', isoCode: 'TK'),
  CountryData(code: '+676', name: 'Tonga', flag: '🇹🇴', isoCode: 'TO'),
  CountryData(
      code: '+1-868', name: 'Trinidad and Tobago', flag: '🇹🇹', isoCode: 'TT'),
  CountryData(code: '+216', name: 'Tunisia', flag: '🇹🇳', isoCode: 'TN'),
  CountryData(code: '+90', name: 'Turkey', flag: '🇹🇷', isoCode: 'TR'),
  CountryData(code: '+993', name: 'Turkmenistan', flag: '🇹🇲', isoCode: 'TM'),
  CountryData(
      code: '+1-649',
      name: 'Turks and Caicos Islands',
      flag: '🇹🇨',
      isoCode: 'TC'),
  CountryData(code: '+688', name: 'Tuvalu', flag: '🇹🇻', isoCode: 'TV'),

  // U
  CountryData(code: '+256', name: 'Uganda', flag: '🇺🇬', isoCode: 'UG'),
  CountryData(code: '+380', name: 'Ukraine', flag: '🇺🇦', isoCode: 'UA'),
  CountryData(
      code: '+971', name: 'United Arab Emirates', flag: '🇦🇪', isoCode: 'AE'),
  CountryData(code: '+44', name: 'United Kingdom', flag: '🇬🇧', isoCode: 'GB'),
  CountryData(code: '+1', name: 'United States', flag: '🇺🇸', isoCode: 'US'),
  CountryData(code: '+598', name: 'Uruguay', flag: '🇺🇾', isoCode: 'UY'),
  CountryData(code: '+998', name: 'Uzbekistan', flag: '🇺🇿', isoCode: 'UZ'),

  // V
  CountryData(code: '+678', name: 'Vanuatu', flag: '🇻🇺', isoCode: 'VU'),
  CountryData(code: '+379', name: 'Vatican City', flag: '🇻🇦', isoCode: 'VA'),
  CountryData(code: '+58', name: 'Venezuela', flag: '🇻🇪', isoCode: 'VE'),
  CountryData(code: '+84', name: 'Vietnam', flag: '🇻🇳', isoCode: 'VN'),
  CountryData(
      code: '+1-284',
      name: 'Virgin Islands (British)',
      flag: '🇻🇬',
      isoCode: 'VG'),
  CountryData(
      code: '+1-340', name: 'Virgin Islands (US)', flag: '🇻🇮', isoCode: 'VI'),

  // W
  CountryData(
      code: '+681', name: 'Wallis and Futuna', flag: '🇼🇫', isoCode: 'WF'),

  // Y
  CountryData(code: '+967', name: 'Yemen', flag: '🇾🇪', isoCode: 'YE'),

  // Z
  CountryData(code: '+260', name: 'Zambia', flag: '🇿🇲', isoCode: 'ZM'),
  CountryData(code: '+263', name: 'Zimbabwe', flag: '🇿🇼', isoCode: 'ZW'),
];

/// Popular/frequently used countries (for quick access)
final List<CountryData> popularCountries = [
  CountryData(code: '+1', name: 'United States', flag: '🇺🇸', isoCode: 'US'),
  CountryData(code: '+1', name: 'Canada', flag: '🇨🇦', isoCode: 'CA'),
  CountryData(code: '+44', name: 'United Kingdom', flag: '🇬🇧', isoCode: 'GB'),
  CountryData(code: '+91', name: 'India', flag: '🇮🇳', isoCode: 'IN'),
  CountryData(code: '+86', name: 'China', flag: '🇨🇳', isoCode: 'CN'),
  CountryData(code: '+61', name: 'Australia', flag: '🇦🇺', isoCode: 'AU'),
  CountryData(code: '+234', name: 'Nigeria', flag: '🇳🇬', isoCode: 'NG'),
  CountryData(code: '+237', name: 'Cameroon', flag: '🇨🇲', isoCode: 'CM'),
  CountryData(code: '+27', name: 'South Africa', flag: '🇿🇦', isoCode: 'ZA'),
  CountryData(code: '+254', name: 'Kenya', flag: '🇰🇪', isoCode: 'KE'),
  CountryData(code: '+233', name: 'Ghana', flag: '🇬🇭', isoCode: 'GH'),
  CountryData(code: '+81', name: 'Japan', flag: '🇯🇵', isoCode: 'JP'),
  CountryData(code: '+82', name: 'South Korea', flag: '🇰🇷', isoCode: 'KR'),
  CountryData(code: '+49', name: 'Germany', flag: '🇩🇪', isoCode: 'DE'),
  CountryData(code: '+33', name: 'France', flag: '🇫🇷', isoCode: 'FR'),
  CountryData(code: '+55', name: 'Brazil', flag: '🇧🇷', isoCode: 'BR'),
  CountryData(code: '+52', name: 'Mexico', flag: '🇲🇽', isoCode: 'MX'),
];
