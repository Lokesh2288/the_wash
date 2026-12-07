import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/language_provider.dart';
import '../../../../generated/l10n/app_localizations.dart';

class _LanguageOption {
  final String code;
  final String nativeName;
  final String englishName;
  final String subtitle;
  final String badgeText;
  final bool isPopular;

  const _LanguageOption({
    required this.code,
    required this.nativeName,
    required this.englishName,
    required this.subtitle,
    required this.badgeText,
    this.isPopular = false,
  });
}

class ChangeLanguageScreen extends ConsumerStatefulWidget {
  const ChangeLanguageScreen({super.key});

  @override
  ConsumerState<ChangeLanguageScreen> createState() =>
      _ChangeLanguageScreenState();
}

class _ChangeLanguageScreenState extends ConsumerState<ChangeLanguageScreen> {
  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _bgSurface = Color(0xFFF8F9FA);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _mutedText = Color(0xFF696969);
  static const Color _borderColor = Color(0xFFE5E7EB);

  static const List<_LanguageOption> _languages = [
    _LanguageOption(
      code: 'en',
      nativeName: 'English',
      englishName: 'English',
      subtitle: 'Continue in English',
      badgeText: 'EN',
      isPopular: true,
    ),
    _LanguageOption(
      code: 'hi',
      nativeName: 'हिन्दी',
      englishName: 'Hindi',
      subtitle: 'हिन्दी में जारी रखें',
      badgeText: 'हि',
      isPopular: true,
    ),
    _LanguageOption(
      code: 'mr',
      nativeName: 'मराठी',
      englishName: 'Marathi',
      subtitle: 'मराठीत सुरू ठेवा',
      badgeText: 'म',
      isPopular: true,
    ),
    _LanguageOption(
      code: 'gu',
      nativeName: 'ગુજરાતી',
      englishName: 'Gujarati',
      subtitle: 'ગુજરાતીમાં ચાલુ રાખો',
      badgeText: 'ગુ',
      isPopular: true,
    ),
    _LanguageOption(
      code: 'bn',
      nativeName: 'বাংলা',
      englishName: 'Bengali',
      subtitle: 'বাংলায় চালিয়ে যান',
      badgeText: 'বাং',
      isPopular: true,
    ),
    _LanguageOption(
      code: 'ta',
      nativeName: 'தமிழ்',
      englishName: 'Tamil',
      subtitle: 'தமிழில் தொடரவும்',
      badgeText: 'த',
      isPopular: true,
    ),
    _LanguageOption(
      code: 'te',
      nativeName: 'తెలుగు',
      englishName: 'Telugu',
      subtitle: 'తెలుగులో కొనసాగించండి',
      badgeText: 'తె',
      isPopular: true,
    ),
    _LanguageOption(
      code: 'kn',
      nativeName: 'ಕನ್ನಡ',
      englishName: 'Kannada',
      subtitle: 'ಕನ್ನಡದಲ್ಲಿ ಮುಂದುವರಿಸಿ',
      badgeText: 'ಕ',
    ),
    _LanguageOption(
      code: 'ml',
      nativeName: 'മലയാളം',
      englishName: 'Malayalam',
      subtitle: 'മലയാളത്തിൽ തുടരുക',
      badgeText: 'മ',
    ),
    _LanguageOption(
      code: 'pa',
      nativeName: 'ਪੰਜਾਬੀ',
      englishName: 'Punjabi',
      subtitle: 'ਪੰਜਾਬੀ ਵਿੱਚ ਜਾਰੀ ਰੱਖੋ',
      badgeText: 'ਪੰ',
    ),
    _LanguageOption(
      code: 'or',
      nativeName: 'ଓଡ଼ିଆ',
      englishName: 'Odia',
      subtitle: 'ଓଡ଼ିଆରେ ଜାରି ରଖନ୍ତୁ',
      badgeText: 'ଓ',
    ),
  ];

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_LanguageOption> get _filteredLanguages {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _languages;

    return _languages.where((lang) {
      return lang.nativeName.toLowerCase().contains(query) ||
          lang.englishName.toLowerCase().contains(query) ||
          lang.subtitle.toLowerCase().contains(query) ||
          lang.code.toLowerCase().contains(query);
    }).toList();
  }

  void _onSelectLanguage(_LanguageOption option) {
    ref.read(languageProvider.notifier).changeLanguage(option.code);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
              'Language set to ${option.nativeName} (${option.englishName})'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(languageProvider);
    final l10n = AppLocalizations.of(context);
    final selectedLanguage = locale.languageCode;
    final filtered = _filteredLanguages;
    final popular = _languages.where((l) => l.isPopular).toList();

    return Scaffold(
      backgroundColor: _bgSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _inkDark,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          l10n?.changeLanguage ?? 'Change Language',
          style: const TextStyle(
            color: _inkDark,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: Column(
        children: [
          // Top Search & Quick Chips Container
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n?.selectLanguage ?? 'Choose your preferred app language',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: _mutedText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  style: const TextStyle(fontSize: 14.5, color: _inkDark),
                  decoration: InputDecoration(
                    hintText: 'Search language (e.g. Hindi, Marathi, Tamil)...',
                    hintStyle: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF9CA3AF),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _mutedText,
                      size: 20,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: _mutedText,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                        : null,
                    filled: true,
                    fillColor: _bgSurface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: _primaryOrange,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
                if (_searchQuery.isEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: popular.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final item = popular[index];
                        final isSelected = item.code == selectedLanguage;
                        return ChoiceChip(
                          label: Text(
                            '${item.nativeName} · ${item.englishName}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : _inkDark,
                            ),
                          ),
                          selected: isSelected,
                          onSelected: (_) => _onSelectLanguage(item),
                          selectedColor: _primaryOrange,
                          backgroundColor: _bgSurface,
                          side: BorderSide(
                            color: isSelected ? _primaryOrange : _borderColor,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                          materialTapTargetSize:
                          MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Language List
          Expanded(
            child: filtered.isEmpty
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.translate_rounded,
                      size: 42,
                      color: Color(0xFF9CA3AF),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No matching language for "$_searchQuery"',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: _inkDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Try searching in English or native script.',
                      style: TextStyle(
                        fontSize: 13,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            )
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              itemCount: filtered.length + 1,
              separatorBuilder: (_, index) =>
                  SizedBox(
                    height: index == filtered.length - 1 ? 14 : 10,
                  ),
              itemBuilder: (context, index) {
                if (index == filtered.length) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _primaryOrangeSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _primaryOrange.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          color: _primaryOrange,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Your language preference is saved automatically across sessions.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _inkDark,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final option = filtered[index];
                return _LanguageCard(
                  option: option,
                  selected: option.code == selectedLanguage,
                  onTap: () => _onSelectLanguage(option),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  final _LanguageOption option;
  final bool selected;
  final VoidCallback onTap;

  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _mutedText = Color(0xFF696969);
  static const Color _borderColor = Color(0xFFE5E7EB);

  const _LanguageCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: selected
                ? _primaryOrangeSoft.withValues(alpha: 0.45)
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _primaryOrange : _borderColor,
              width: selected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                height: 44,
                width: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? _primaryOrange : _primaryOrangeSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  option.badgeText,
                  style: TextStyle(
                    color: selected ? Colors.white : _primaryOrange,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          option.nativeName,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: _inkDark,
                          ),
                        ),
                        if (option.nativeName != option.englishName) ...[
                          const SizedBox(width: 6),
                          Text(
                            '(${option.englishName})',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: _mutedText,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      option.subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? _primaryOrange : const Color(0xFFD1D5DB),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}