import '../models/store_models.dart';

/// Result object for location-based delivery fee calculation
class DeliveryFeeResult {
  final double amount;
  final String region; // 'Kerala', 'Outside Kerala', 'Unknown'
  final String rule; // 'KERALA_STANDARD', 'INDIA_STANDARD', 'INVALID_LOCATION'
  final bool isValid;
  final String? errorMessage;

  const DeliveryFeeResult({
    required this.amount,
    required this.region,
    required this.rule,
    this.isValid = true,
    this.errorMessage,
  });

  bool get isKerala => region == 'Kerala';
}

/// Store-wide configurable delivery fee settings
class StoreDeliverySettings {
  double keralaDeliveryFee;
  double outsideKeralaDeliveryFee;
  bool isFreeDeliveryAllowed;

  StoreDeliverySettings({
    this.keralaDeliveryFee = 70.0,
    this.outsideKeralaDeliveryFee = 100.0,
    this.isFreeDeliveryAllowed = false,
  });
}

/// Central Delivery Fee Calculation Service (Single Source of Truth)
class DeliveryFeeService {
  static final StoreDeliverySettings settings = StoreDeliverySettings();

  // Known Kerala aliases
  static final Set<String> _keralaAliases = {
    'kerala',
    'kl',
    'keralam',
    'kerla',
    'kerala state',
    'keral',
  };

  // Known other Indian States & UTs
  static final Set<String> _otherIndianStates = {
    'tamil nadu',
    'tamilnadu',
    'tn',
    'karnataka',
    'ka',
    'maharashtra',
    'mh',
    'delhi',
    'dl',
    'new delhi',
    'telangana',
    'ts',
    'andhra pradesh',
    'ap',
    'gujarat',
    'gj',
    'rajasthan',
    'rj',
    'uttar pradesh',
    'up',
    'west bengal',
    'wb',
    'madhya pradesh',
    'mp',
    'punjab',
    'pb',
    'haryana',
    'hr',
    'bihar',
    'br',
    'odisha',
    'or',
    'orissa',
    'assam',
    'as',
    'goa',
    'ga',
    'chandigarh',
    'ch',
    'chhattisgarh',
    'cg',
    'jharkhand',
    'jk',
    'uttarakhand',
    'uk',
    'himachal pradesh',
    'hp',
    'jammu and kashmir',
    'jammu & kashmir',
    'j&k',
    'puducherry',
    'pondicherry',
    'py',
    'manipur',
    'mn',
    'meghalaya',
    'ml',
    'mizoram',
    'mz',
    'nagaland',
    'nl',
    'sikkim',
    'sk',
    'tripura',
    'tr',
    'arunachal pradesh',
    'ar',
    'ladakh',
  };

  // Primary Kerala Cities & Towns
  static final Set<String> _keralaCities = {
    'kozhikode',
    'calicut',
    'malappuram',
    'pandikkad',
    'manjeri',
    'perinthalmanna',
    'tirur',
    'ernakulam',
    'kochi',
    'cochin',
    'thiruvananthapuram',
    'trivandrum',
    'thrissur',
    'trichur',
    'kollam',
    'quilon',
    'palakkad',
    'palghat',
    'kannur',
    'cannanore',
    'alappuzha',
    'alleppey',
    'kottayam',
    'kasaragod',
    'kasargod',
    'wayanad',
    'kalpetta',
    'sulthan bathery',
    'mananthavady',
    'pathanamthitta',
    'thiruvalla',
    'idukki',
    'thodupuzha',
    'munnar',
    'aluva',
    'angamaly',
    'guruvayur',
    'kunnamkulam',
    'vadakara',
    'thalassery',
    'payyanur',
    'koyilandy',
    'kondotty',
    'ponnani',
    'changanassery',
    'kayamkulam',
    'neyyattinkara',
    'nedumangad',
    'attingal',
    'varkala',
  };

  /// Authoritative method to calculate delivery fee for a given StoreAddress
  static DeliveryFeeResult calculate(StoreAddress? address) {
    if (address == null) {
      return DeliveryFeeResult(
        amount: settings.keralaDeliveryFee,
        region: 'Kerala',
        rule: 'KERALA_STANDARD',
        isValid: false,
        errorMessage: 'Please select or add a delivery address.',
      );
    }

    // 1. Completeness Validation
    if (address.fullName.trim().isEmpty ||
        address.phone.trim().isEmpty ||
        address.addressLine1.trim().isEmpty ||
        address.city.trim().isEmpty ||
        address.state.trim().isEmpty ||
        address.postalCode.trim().isEmpty) {
      return DeliveryFeeResult(
        amount: settings.keralaDeliveryFee,
        region: 'Unknown',
        rule: 'INVALID_LOCATION',
        isValid: false,
        errorMessage: 'Please complete your delivery address.',
      );
    }

    // 2. Country Validation
    final countryNormalized = address.country.trim().toLowerCase();
    if (countryNormalized.isNotEmpty &&
        countryNormalized != 'india' &&
        countryNormalized != 'in' &&
        countryNormalized != 'bharat') {
      return const DeliveryFeeResult(
        amount: 0.0,
        region: 'International',
        rule: 'UNSUPPORTED_COUNTRY',
        isValid: false,
        errorMessage: 'Currently we deliver only within India.',
      );
    }

    final stateNormalized = _normalizeString(address.state);
    final cityNormalized = _normalizeString(address.city);
    final pin = address.postalCode.replaceAll(RegExp(r'[^0-9]'), '').trim();

    // 3. Priority 1: State Name Matching
    if (_keralaAliases.contains(stateNormalized)) {
      return DeliveryFeeResult(
        amount: settings.keralaDeliveryFee,
        region: 'Kerala',
        rule: 'KERALA_STANDARD',
      );
    }

    if (_otherIndianStates.contains(stateNormalized)) {
      return DeliveryFeeResult(
        amount: settings.outsideKeralaDeliveryFee,
        region: 'Outside Kerala',
        rule: 'INDIA_STANDARD',
      );
    }

    // 4. Priority 2: PIN Code Checking
    // Kerala PIN codes belong to 67xxxx, 68xxxx, 69xxxx
    if (pin.length == 6) {
      final prefix2 = pin.substring(0, 2);
      if (prefix2 == '67' || prefix2 == '68' || prefix2 == '69') {
        return DeliveryFeeResult(
          amount: settings.keralaDeliveryFee,
          region: 'Kerala',
          rule: 'KERALA_STANDARD',
        );
      } else {
        // Valid 6-digit Indian PIN code starting outside Kerala
        return DeliveryFeeResult(
          amount: settings.outsideKeralaDeliveryFee,
          region: 'Outside Kerala',
          rule: 'INDIA_STANDARD',
        );
      }
    }

    // 5. Priority 3: City Fallback Checking
    if (_keralaCities.contains(cityNormalized)) {
      return DeliveryFeeResult(
        amount: settings.keralaDeliveryFee,
        region: 'Kerala',
        rule: 'KERALA_STANDARD',
      );
    }

    // 6. Unknown / Unverified Location
    return DeliveryFeeResult(
      amount: settings.outsideKeralaDeliveryFee,
      region: 'Outside Kerala',
      rule: 'INDIA_STANDARD',
      isValid: true,
      errorMessage: 'Please confirm your delivery location.',
    );
  }

  static String _normalizeString(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
