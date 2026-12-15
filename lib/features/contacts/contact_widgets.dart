part of '../../main.dart';

class _ConversationDirectionDropdown extends StatelessWidget {
  const _ConversationDirectionDropdown({
    required this.selectedValue,
    required this.onSelected,
  });

  final String? selectedValue;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('conversation-direction-options'),
    decoration: BoxDecoration(
      color: context.appColors.surfaceSoft,
      border: Border.all(color: context.appColors.border),
      borderRadius: BorderRadius.circular(appRadius),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (
          var index = 0;
          index < _conversationDirectionOptions.length;
          index++
        )
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (index > 0)
                Divider(height: 1, color: context.appColors.border),
              InkWell(
                onTap: () {
                  final value = _conversationDirectionOptions[index].value;
                  onSelected(selectedValue == value ? null : value);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _conversationDirectionOptions[index].label,
                          style: TextStyle(
                            color: context.appColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        selectedValue ==
                                _conversationDirectionOptions[index].value
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        size: 20,
                        color:
                            selectedValue ==
                                _conversationDirectionOptions[index].value
                            ? context.appColors.brand
                            : context.appColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

class ContactTile extends StatefulWidget {
  const ContactTile({
    super.key,
    required this.contact,
    this.primaryActionIcon = Icons.event_available_outlined,
    this.primaryActionLabel = '',
    this.onPrimaryAction,
    this.onDelete,
    required this.onContactChanged,
    this.resetSignal = 0,
    this.showContactTypePill = true,
    this.showMeetingHeader = false,
    this.showMeetingActions = false,
    this.meetingDetailsMode = false,
    this.flatHistoryStyle = false,
    this.bottomSpacing,
    this.horizontalPadding = 10,
    this.dashboardBorder = false,
    this.onOpened,
    this.notePreview,
    this.primaryActionColor = appBrand,
    this.secondaryActionIcon = Icons.delete_outline,
    this.secondaryActionLabel = 'Usuń',
    this.secondaryActionColor = appDanger,
    this.secondaryConfirmationTitle = 'Czy na pewno chcesz usunąć?',
    this.secondaryConfirmationMessage = '',
  });

  final Contact contact;
  final IconData primaryActionIcon;
  final String primaryActionLabel;
  final Future<void> Function()? onPrimaryAction;
  final Future<void> Function()? onDelete;
  final ValueChanged<Contact> onContactChanged;
  final int resetSignal;
  final bool showContactTypePill;
  final bool showMeetingHeader;
  final bool showMeetingActions;
  final bool meetingDetailsMode;
  final bool flatHistoryStyle;
  final double? bottomSpacing;
  final double horizontalPadding;
  final bool dashboardBorder;
  final VoidCallback? onOpened;
  final String? notePreview;
  final Color primaryActionColor;
  final IconData secondaryActionIcon;
  final String secondaryActionLabel;
  final Color secondaryActionColor;
  final String secondaryConfirmationTitle;
  final String secondaryConfirmationMessage;

  @override
  State<ContactTile> createState() => _ContactTileState();
}

class _ContactSortBar extends StatelessWidget {
  const _ContactSortBar({
    required this.selectedMode,
    required this.contactCount,
    required this.onChanged,
    required this.columns,
    required this.onColumnsChanged,
  });

  final String selectedMode;
  final int contactCount;
  final ValueChanged<String> onChanged;
  final int columns;
  final ValueChanged<int> onColumnsChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: _ContactSortDropdown(
              selectedMode: selectedMode,
              onChanged: onChanged,
            ),
          ),
          const SizedBox(width: 8),
          _ContactCountBadge(count: contactCount),
          const SizedBox(width: 8),
          _ContactLayoutTile(columns: columns, onChanged: onColumnsChanged),
        ],
      ),
    );
  }
}

class _ContactLayoutTile extends StatelessWidget {
  const _ContactLayoutTile({required this.columns, required this.onChanged});

  final int columns;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: context.appColors.surfaceSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final value in [1, 2, 3])
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => onChanged(value),
              child: Container(
                width: 25,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: columns == value
                      ? context.appColors.brandSoft
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  value.toString(),
                  style: TextStyle(
                    color: columns == value
                        ? context.appColors.brand
                        : context.appColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ContactCountBadge extends StatelessWidget {
  const _ContactCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: context.appColors.surfaceSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.appColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Zebrane kontakty',
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            count.toString(),
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactSortDropdown extends StatelessWidget {
  const _ContactSortDropdown({
    required this.selectedMode,
    required this.onChanged,
  });

  final String selectedMode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ContactStatus>>(
      valueListenable: _customContactStatusesNotifier,
      builder: (context, _, child) {
        final contactTypeItems = _statusesForStage('contact_type')
            .map(
              (type) => DropdownMenuItem<String>(
                value: 'type:${type.value}',
                child: _ContactSortDropdownLabel(
                  icon: Icons.label_outline,
                  label: type.label,
                ),
              ),
            )
            .toList();
        final availableModes = {
          'latest',
          'quality',
          'important',
          for (final item in contactTypeItems) item.value!,
        };
        final safeMode = availableModes.contains(selectedMode)
            ? selectedMode
            : 'latest';

        return Material(
          color: context.appColors.surfaceSoft,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 34,
            constraints: const BoxConstraints(minWidth: 0),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: context.appColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: safeMode,
                isDense: true,
                isExpanded: true,
                icon: Icon(
                  Icons.keyboard_arrow_down,
                  size: appIconSize,
                  color: context.appColors.textSecondary,
                ),
                dropdownColor: context.appColors.surfaceSoft,
                borderRadius: BorderRadius.circular(8),
                onChanged: (value) {
                  if (value == null) return;
                  onChanged(value);
                },
                items: [
                  const DropdownMenuItem<String>(
                    value: 'latest',
                    child: _ContactSortDropdownLabel(
                      icon: Icons.schedule_outlined,
                      label: 'Najnowsze',
                    ),
                  ),
                  const DropdownMenuItem<String>(
                    value: 'oldest',
                    child: _ContactSortDropdownLabel(
                      icon: Icons.schedule_outlined,
                      label: 'Najstarsze',
                    ),
                  ),
                  const DropdownMenuItem<String>(
                    value: 'quality',
                    child: _ContactSortDropdownLabel(
                      icon: Icons.star_rounded,
                      label: 'Jakość',
                    ),
                  ),
                  const DropdownMenuItem<String>(
                    value: 'important',
                    child: _ContactSortDropdownLabel(
                      icon: Icons.star,
                      label: 'Ulubione',
                    ),
                  ),
                  ...contactTypeItems,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ContactSortDropdownLabel extends StatelessWidget {
  const _ContactSortDropdownLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.max,
      children: [
        Icon(icon, size: appIconSize, color: context.appColors.textSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ContactDetailsInfoRow extends StatelessWidget {
  const _ContactDetailsInfoRow({
    required this.label,
    required this.value,
    this.controller,
    this.onChanged,
    this.keyboardType,
    this.child,
    this.icon,
    this.showDivider = true,
    this.onTap,
    this.hideLeading = false,
    this.contentMinHeight,
  });

  final String label;
  final String value;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final Widget? child;
  final IconData? icon;
  final bool showDivider;
  final VoidCallback? onTap;
  final bool hideLeading;
  final double? contentMinHeight;

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      color: context.appColors.textPrimary,
      fontSize: icon != null ? 11 : 14,
      fontWeight: FontWeight.w700,
      height: icon != null ? 1.3 : 1.25,
    );
    final content =
        child ??
        (controller != null
            ? TextField(
                controller: controller,
                keyboardType: keyboardType,
                maxLines: keyboardType == TextInputType.phone ? 1 : null,
                style: textStyle,
                decoration: InputDecoration.collapsed(
                  hintText: 'Brak',
                  hintStyle: textStyle.copyWith(
                    color: context.appColors.textSecondary,
                  ),
                ),
                onChanged: onChanged,
              )
            : Text(
                value.trim().isEmpty ? 'Brak' : value.trim(),
                style: textStyle,
              ));
    if (icon != null) {
      return InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: contentMinHeight == null ? 6 : 0,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: contentMinHeight ?? 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (!hideLeading)
                      SizedBox(
                        width: 20,
                        child: Tooltip(
                          message: label,
                          child: Icon(
                            icon,
                            size: 18,
                            color: context.appColors.textSecondary,
                          ),
                        ),
                      ),
                    if (!hideLeading) const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(label: label, child: content),
                    ),
                  ],
                ),
              ),
            ),
            if (showDivider)
              Padding(
                padding: const EdgeInsets.only(left: 28),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: context.appColors.border,
                ),
              ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          content,
        ],
      ),
    );
  }
}

class _ContactDetailPicker extends StatelessWidget {
  const _ContactDetailPicker({
    required this.label,
    required this.value,
    required this.onTap,
    this.showArrow = false,
    this.leading,
  });

  final String label;
  final Widget value;
  final VoidCallback? onTap;
  final bool showArrow;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Center(
            child: Semantics(
              label: label,
              child: Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 8)],
                  Expanded(child: value),
                  if (showArrow)
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: context.appColors.brand,
                    ),
                ],
              ),
            ),
          ),
        ),
        Divider(height: 1, thickness: 1, color: context.appColors.border),
      ],
    ),
  );
}

class _ContactTileState extends State<ContactTile> {
  late Contact _displayContact;
  bool _leftActionsOpen = false;

  double _dragOffset = 0;

  @override
  void initState() {
    super.initState();
    _displayContact = widget.contact;
  }

  @override
  void didUpdateWidget(covariant ContactTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contact != widget.contact) {
      _displayContact = widget.contact;
    }
    if (oldWidget.resetSignal != widget.resetSignal) {
      setState(() {
        _leftActionsOpen = false;

        _dragOffset = 0;
      });
    }
    if (oldWidget.showMeetingActions && !widget.showMeetingActions) {
      setState(() {
        _leftActionsOpen = false;

        _dragOffset = 0;
      });
    }
  }

  Future<void> _pickAndSaveContactTypes(
    BuildContext context,
    Contact contact,
  ) async {
    final currentTypes = _contactTypeValuesFromRaw(contact.contactType);
    final selected = await _showContactTypesPicker(
      context,
      selectedValue: currentTypes.isEmpty ? null : currentTypes.first,
      onOpenSettings: () =>
          _pushSettingsSubpage(context, const ContactStatusesPage()),
    );
    if (!mounted) return;
    final nextRaw = selected;
    if (nextRaw == contact.contactType) return;

    try {
      final updatedData = await _supabase
          .from('contacts')
          .update({'contact_type': nextRaw})
          .eq('id', contact.id)
          .select()
          .single();
      if (!mounted) return;
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_type_changed',
        eventNote: 'Zmieniono produkt.',
        metadata: {
          'previous_contact_type': contact.contactType,
          'next_contact_type': nextRaw,
        },
      );
      setState(() => _displayContact = updatedContact);
      widget.onContactChanged(updatedContact);
    } on PostgrestException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<Contact?> _fetchFreshContact(Contact contact) async {
    try {
      final data = await _supabase
          .from('contacts')
          .select()
          .eq('id', contact.id)
          .maybeSingle();
      if (data == null) return null;
      return Contact.fromMap(Map<String, dynamic>.from(data));
    } on PostgrestException {
      return null;
    }
  }

  Future<void> _openContactDetails(
    BuildContext context,
    Contact contact,
  ) async {
    widget.onOpened?.call();
    final updatedContact = widget.meetingDetailsMode
        ? await showMeetingDetailsSheet(context, contact)
        : await showContactDetailsSheet(
            context,
            contact,
            allowMeetingActions: widget.showMeetingActions,
          );
    if (!mounted) return;

    final nextContact = updatedContact ?? await _fetchFreshContact(contact);
    if (!mounted || nextContact == null) return;

    setState(() => _displayContact = nextContact);
    widget.onContactChanged(nextContact);
  }

  Future<void> _toggleWaitingContactFromTile(Contact contact) async {
    final isWaiting = contact.contactNotification != null;
    final waitingDate = isWaiting ? null : DateTime.now();
    try {
      final updatedData = await _supabase
          .from('contacts')
          .update({'contact_notification': waitingDate?.toIso8601String()})
          .eq('id', contact.id)
          .select()
          .single();
      if (!mounted) return;
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_waiting_changed',
        eventNote: isWaiting
            ? 'Przywrócono kontakt do aktywnej rotacji.'
            : 'Oznaczono kontakt jako do przeczekania.',
        metadata: {'is_waiting': !isWaiting},
      );
      if (!mounted) return;
      setState(() => _displayContact = updatedContact);
      widget.onContactChanged(updatedContact);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final contact = _displayContact;
    final contactTypeStatuses = _contactTypeStatusesFor(contact);
    final subtitle = _contactSubtitle(contact);
    final isMeetingTile =
        widget.showMeetingHeader &&
        _stageForContactStatus(contact.status) == 'meeting';
    final showContactHeader = !isMeetingTile && widget.showContactTypePill;
    final isWaitingContact = contact.contactNotification != null;
    final swipeEnabled =
        isMeetingTile &&
        (widget.onPrimaryAction != null || widget.onDelete != null);
    return Padding(
      padding: EdgeInsets.only(
        bottom:
            widget.bottomSpacing ??
            (widget.flatHistoryStyle
                ? 0
                : isMeetingTile
                ? 8
                : 10),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompactCard = constraints.maxWidth < 220;
          final actionThreshold = constraints.maxWidth * 0.3;
          final deleteActionWidth = actionThreshold;
          final primaryActionWidth = widget.showMeetingActions
              ? actionThreshold
              : 0.0;
          final tile = Material(
            color: ContactAppearance.forContact(
              contact,
            ).color.withValues(alpha: 0.10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                widget.flatHistoryStyle
                    ? 0
                    : widget.dashboardBorder
                    ? 6
                    : 8,
              ),
              side: widget.flatHistoryStyle
                  ? BorderSide.none
                  : BorderSide(
                      color: widget.dashboardBorder
                          ? context.appColors.border
                          : ContactAppearance.forContact(contact).color,
                      width: 1,
                    ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(
                widget.flatHistoryStyle
                    ? 0
                    : widget.dashboardBorder
                    ? 6
                    : 8,
              ),
              onTap: () => _openContactDetails(context, contact),
              onLongPress: isMeetingTile ? null : () {},
              child: Padding(
                padding: isMeetingTile
                    ? EdgeInsets.symmetric(
                        horizontal: widget.horizontalPadding,
                        vertical: widget.flatHistoryStyle ? 8 : 12,
                      )
                    : const EdgeInsets.fromLTRB(10, 10, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showContactHeader) ...[
                      Row(
                        children: [
                          Expanded(
                            child: isMeetingTile
                                ? Text(
                                    _meetingDateTimeText(contact),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: context.appColors.textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () => _pickAndSaveContactTypes(
                                      context,
                                      contact,
                                    ),
                                    child: _ContactTypeDots(
                                      statuses: contactTypeStatuses,
                                      onAddTap: () => _pickAndSaveContactTypes(
                                        context,
                                        contact,
                                      ),
                                    ),
                                  ),
                          ),
                          if (isMeetingTile) ...[
                            const SizedBox(width: 10),
                            Text(
                              _meetingLocality(contact),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.appColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          if (!isMeetingTile && isWaitingContact) ...[
                            const SizedBox(width: 8),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () =>
                                  _toggleWaitingContactFromTile(contact),
                              child: Padding(
                                padding: EdgeInsets.all(2),
                                child: Icon(
                                  Icons.schedule_outlined,
                                  size: appIconSize,
                                  color: context.appColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: context.appColors.border,
                      ),
                      const SizedBox(height: 4),
                    ],
                    if (isMeetingTile)
                      _meetingColumns(contact)
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    contact.contactName.isEmpty
                                        ? 'Bez nazwy'
                                        : contact.contactName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: context.appColors.textPrimary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                                if (!isMeetingTile &&
                                    !isCompactCard &&
                                    contact.phone.trim().isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      contact.phone.trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: context.appColors.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (isMeetingTile) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final field in [
                                    (
                                      Icons.phone_outlined,
                                      contact.phone.trim(),
                                    ),
                                    (
                                      Icons.location_on_outlined,
                                      _displayTileContactAddress(contact),
                                    ),
                                  ]) ...[
                                    if (field.$1 == Icons.location_on_outlined)
                                      const SizedBox(height: 5),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          field.$1,
                                          size: 14,
                                          color:
                                              context.appColors.textSecondary,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            field.$2,
                                            maxLines:
                                                field.$1 == Icons.phone_outlined
                                                ? 1
                                                : 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color:
                                                  context.appColors.textPrimary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          ...[
                            if (isMeetingTile || !isCompactCard)
                              const SizedBox(width: 10),
                            if (isMeetingTile)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Tooltip(
                                    message: contact.address.trim().isEmpty
                                        ? 'Brak adresu'
                                        : contact.address.trim(),
                                    preferBelow: false,
                                    showDuration: Duration.zero,
                                    child: IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: contact.address.trim().isEmpty
                                          ? null
                                          : () => _openMap(
                                              context,
                                              contact.address,
                                              preferAppleMaps: true,
                                            ),
                                      icon: const Icon(
                                        Icons.home_outlined,
                                        semanticLabel: 'Nawiguj',
                                      ),
                                    ),
                                  ),
                                  Tooltip(
                                    message: contact.phone.trim().isEmpty
                                        ? 'Brak numeru telefonu'
                                        : contact.phone.trim(),
                                    preferBelow: false,
                                    showDuration: Duration.zero,
                                    child: IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: contact.phone.trim().isEmpty
                                          ? null
                                          : () => _callPhone(
                                              context,
                                              contact.phone,
                                            ),
                                      icon: const Icon(
                                        Icons.phone_outlined,
                                        semanticLabel: 'Zadzwoń',
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: contact.phone.trim().isEmpty
                                        ? null
                                        : () =>
                                              _sendSms(context, contact.phone),
                                    icon: const Icon(
                                      Icons.sms_outlined,
                                      semanticLabel: 'Wyślij SMS',
                                    ),
                                  ),
                                ],
                              )
                            else if (!isCompactCard)
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth * 0.34,
                                ),
                                child: Text(
                                  _displayTileContactAddress(contact).isEmpty
                                      ? 'Brak adresu'
                                      : _displayTileContactAddress(contact),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    color: context.appColors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    height: 1.12,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    if (isCompactCard && !isMeetingTile) ...[
                      ...[
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.phone_outlined,
                              size: 14,
                              color: context.appColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                contact.phone.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.appColors.textPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 5),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: context.appColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _displayTileContactAddress(contact),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.appColors.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (!(isMeetingTile && !widget.flatHistoryStyle) &&
                        (subtitle.isNotEmpty ||
                            (isCompactCard && !isMeetingTile))) ...[
                      SizedBox(height: isCompactCard && !isMeetingTile ? 5 : 4),
                      if (!isCompactCard || isMeetingTile) ...[
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: context.appColors.border,
                        ),
                        const SizedBox(height: 4),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isCompactCard && !isMeetingTile) ...[
                            Icon(
                              Icons.sticky_note_2_outlined,
                              size: 14,
                              color: context.appColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: SizedBox(
                              height: isCompactCard && !isMeetingTile
                                  ? MediaQuery.textScalerOf(context).scale(12) *
                                        1.4 *
                                        3
                                  : null,
                              child: Text(
                                subtitle,
                                maxLines: isCompactCard && !isMeetingTile
                                    ? 3
                                    : 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.appColors.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  height: isCompactCard && !isMeetingTile
                                      ? 1.4
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
          if (!swipeEnabled) return tile;
          return GestureDetector(
            onHorizontalDragUpdate: (details) {
              if (!swipeEnabled) return;
              setState(() {
                final nextOffset = _dragOffset + details.delta.dx;
                _dragOffset = nextOffset.clamp(
                  -deleteActionWidth,
                  primaryActionWidth,
                );
                _leftActionsOpen = _dragOffset > 42;
              });
            },
            onHorizontalDragEnd: (details) async {
              if (!swipeEnabled) return;
              if (widget.showMeetingActions && _dragOffset >= actionThreshold) {
                setState(() {
                  _dragOffset = primaryActionWidth;
                  _leftActionsOpen = true;
                });
                await _confirmPrimaryAction(context);
                if (!mounted) return;
                setState(() {
                  _dragOffset = 0;
                  _leftActionsOpen = false;
                });
              } else if (_dragOffset <= -deleteActionWidth) {
                setState(() {
                  _dragOffset = 0;
                  _leftActionsOpen = false;
                });
                await _confirmDelete(context);
              } else {
                setState(() {
                  _dragOffset = 0;
                  _leftActionsOpen = false;
                });
              }
            },
            onHorizontalDragCancel: () {
              if (!swipeEnabled) return;
              setState(() {
                _dragOffset = _leftActionsOpen ? primaryActionWidth : 0;
              });
            },
            child: Stack(
              children: [
                if (widget.showMeetingActions)
                  Positioned.fill(
                    left: 0,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _SwipeActionButton(
                        color: widget.primaryActionColor,
                        icon: widget.primaryActionIcon,
                        label: widget.primaryActionLabel,
                        onPressed: () => _confirmPrimaryAction(context),
                      ),
                    ),
                  ),
                if (swipeEnabled && _dragOffset < 0)
                  Positioned(
                    top: 0,
                    bottom: 0,
                    right: 0,
                    width: (-_dragOffset).clamp(0.0, deleteActionWidth),
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.centerRight,
                        minWidth: constraints.maxWidth,
                        maxWidth: constraints.maxWidth,
                        child: _SwipeDeleteActionPane(
                          iconOpacity:
                              ((-_dragOffset / deleteActionWidth - 0.75) / 0.25)
                                  .clamp(0.0, 1.0),
                          onPressed: () => _confirmDelete(context),
                        ),
                      ),
                    ),
                  ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOutCubic,
                  transform: Matrix4.translationValues(_dragOffset, 0, 0),
                  child: tile,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await _confirmContactAction(
      context: context,
      title: widget.secondaryConfirmationTitle,
      message: widget.secondaryConfirmationMessage,
      actionLabel: widget.secondaryActionLabel,
      actionColor: widget.secondaryActionColor,
    );

    if (confirmed == true) {
      await widget.onDelete?.call();
    }
  }

  Future<void> _confirmPrimaryAction(BuildContext context) async {
    final confirmed = await _confirmContactAction(
      context: context,
      title:
          widget.primaryActionLabel.isEmpty ||
              widget.primaryActionLabel == 'Przywróć do kontaktów'
          ? 'Czy na pewno chcesz przenieść do kontaktów?'
          : 'Umówić spotkanie?',
      message:
          widget.primaryActionLabel.isEmpty ||
              widget.primaryActionLabel == 'Przywróć do kontaktów'
          ? ''
          : 'Kontakt zostanie przeniesiony do sekcji Umówione spotkania.',
      actionLabel: widget.primaryActionLabel.isEmpty
          ? 'Tak'
          : widget.primaryActionLabel,
      actionColor: widget.primaryActionColor,
    );

    if (confirmed == true) {
      await widget.onPrimaryAction?.call();
    }
  }

  Future<bool?> _confirmContactAction({
    required BuildContext context,
    required String title,
    required String message,
    required String actionLabel,
    required Color actionColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 18, 12, 8),
        title: _DialogTitleWithClose(
          title: title,
          onClose: () => Navigator.of(context).pop(false),
        ),
        content: message.isEmpty ? null : Text(message),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: actionColor),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  String _contactSubtitle(Contact contact) {
    if (widget.notePreview != null) return widget.notePreview!;
    if (_stageForContactStatus(contact.status) == 'meeting') {
      return contact.note;
    }

    if (contact.status == 'contact') {
      return contact.note;
    }

    if (contact.status == 'interested') {
      return contact.note.isEmpty
          ? 'Klient chce, ale nie teraz. Wrócić z sugestią.'
          : contact.note;
    }

    if (contact.status == 'meeting_active') {
      return 'Spotkanie trwa... zakończ je wynikiem.';
    }

    return contact.note;
  }

  String _meetingLocality(Contact contact) {
    return _meetingAddressLabel(contact);
  }

  Widget _meetingColumns(Contact contact) {
    if (!widget.flatHistoryStyle) return _verticalMeetingContent(contact);
    final products = _contactTypeStatusesFor(contact);
    final clientType = switch (contact.agentIntuition) {
      'label_decision_maker' || 'decision_maker' => 'Decyzyjny',
      'label_relationship' ||
      'relationship' ||
      'likely_will_sell' => 'Relacyjny',
      _ => 'Brak typu klienta',
    };
    Widget data(String text, {IconData? icon, int lines = 2}) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: context.appColors.textSecondary),
          const SizedBox(width: 4),
        ],
        Expanded(
          child: Text(
            text,
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            contact.contactName.isEmpty ? 'Bez nazwy' : contact.contactName,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              data(_meetingDateTimeText(contact)),
              const SizedBox(height: 5),
              data(
                products.isEmpty
                    ? 'Bez produktu'
                    : products.map((product) => product.label).join(', '),
              ),
              const SizedBox(height: 5),
              data(clientType),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: contact.phone.trim().isEmpty
                    ? null
                    : () => _callPhone(context, contact.phone),
                child: data(
                  contact.phone.trim(),
                  icon: Icons.phone_outlined,
                  lines: 1,
                ),
              ),
              const SizedBox(height: 5),
              InkWell(
                onTap: contact.address.trim().isEmpty
                    ? null
                    : () => _openMap(
                        context,
                        contact.address,
                        preferAppleMaps: true,
                      ),
                child: data(
                  _displayTileContactAddress(contact),
                  icon: Icons.location_on_outlined,
                  lines: 3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _verticalMeetingContent(Contact contact) {
    final address = _displayContactAddress(contact);
    Widget text(String value, {int lines = 1, bool name = false}) =>
        SearchResultText(
          value,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.appColors.textPrimary,
            fontSize: name ? 15 : 11,
            fontWeight: name ? FontWeight.w700 : FontWeight.w400,
            height: 1.3,
          ),
        );
    Widget data(IconData icon, String value, {int lines = 1}) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: context.appColors.textSecondary),
        const SizedBox(width: 4),
        Expanded(child: text(value, lines: lines)),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final name = text(
          contact.contactName.isEmpty ? 'Bez nazwy' : contact.contactName,
          lines: 2,
          name: true,
        );
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            data(Icons.phone_outlined, contact.phone),
            const SizedBox(height: 4),
            data(Icons.location_on_outlined, address, lines: 3),
          ],
        );
        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Nawiguj w Google Maps',
              icon: Icon(
                Icons.home_outlined,
                size: appIconSize,
                color: context.appColors.textPrimary,
              ),
              onPressed: contact.address.trim().isEmpty
                  ? null
                  : () async {
                      final uri = Uri.https('www.google.com', '/maps/dir/', {
                        'api': '1',
                        'destination': address,
                        'travelmode': 'driving',
                        'dir_action': 'navigate',
                      });
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    },
            ),
            IconButton(
              tooltip: 'Zadzwoń',
              icon: Icon(
                Icons.phone_outlined,
                size: appIconSize,
                color: context.appColors.textPrimary,
              ),
              onPressed: contact.phone.trim().isEmpty
                  ? null
                  : () => _callPhone(context, contact.phone),
            ),
          ],
        );
        final narrow = constraints.maxWidth < 300;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            text(_meetingDateTimeText(contact)),
            Divider(height: 17, thickness: 1, color: context.appColors.border),
            if (narrow) ...[
              name,
              const SizedBox(height: 4),
              details,
              Align(alignment: Alignment.centerRight, child: actions),
            ] else
              Row(
                children: [
                  Expanded(child: name),
                  const SizedBox(width: 8),
                  Expanded(child: details),
                  const SizedBox(width: 4),
                  actions,
                ],
              ),
            Divider(height: 17, thickness: 1, color: context.appColors.border),
            text(_contactSubtitle(contact), lines: 2),
          ],
        );
      },
    );
  }

  Widget _meetingCardSeparator({required double top, required double bottom}) =>
      Padding(
        padding: EdgeInsets.only(top: top, bottom: bottom),
        child: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: SizedBox(
              width: (constraints.maxWidth + 20) * 0.6,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  math.max(
                    1,
                    (((constraints.maxWidth + 20) * 0.6) / 7).floor(),
                  ),
                  (_) => SizedBox(
                    width: 4,
                    height: 1,
                    child: ColoredBox(color: context.appColors.border),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  String _meetingDateTimeText(Contact contact) {
    if (contact.contactDate == null) {
      return contact.contactTime.isEmpty ? 'Brak terminu' : contact.contactTime;
    }
    if (contact.contactTime.isEmpty) return _shortDate(contact.contactDate!);
    return _displayDateTime(contact.contactDate!, contact.contactTime);
  }
}

class _DialogTitleWithClose extends StatelessWidget {
  const _DialogTitleWithClose({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: Text(title, maxLines: 3)),
          const SizedBox(width: 8),
          SizedBox(
            width: 36,
            height: 36,
            child: IconButton(
              tooltip: 'Zamknij',
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              onPressed: onClose,
              icon: const Icon(Icons.close, size: appIconSize),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactQualityStars extends StatelessWidget {
  const _ContactQualityStars({
    required this.value,
    this.onChanged,
    this.size = appIconSize,
    this.showEmptyStars = false,
  });

  final int value;
  final ValueChanged<int>? onChanged;
  final double size;
  final bool showEmptyStars;

  @override
  Widget build(BuildContext context) {
    final safeValue = value.clamp(0, _maxContactQualityStars);
    final visibleStars = showEmptyStars ? _maxContactQualityStars : safeValue;
    if (visibleStars == 0) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (var index = 1; index <= visibleStars; index++)
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onChanged == null
                ? null
                : () => onChanged!(safeValue == index ? 0 : index),
            child: Padding(
              padding: EdgeInsets.zero,
              child: Icon(
                index <= safeValue
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                color: index <= safeValue
                    ? const Color(0xFFF0B429)
                    : context.appColors.textPrimary,
                size: size,
              ),
            ),
          ),
      ],
    );
  }
}

class _ContactDetailsSectionTitle extends StatelessWidget {
  const _ContactDetailsSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          text,
          style: TextStyle(
            color: context.appColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(height: 1, color: context.appColors.textSecondary),
        ),
      ],
    );
  }
}

class _ContactDetailsToggle extends StatelessWidget {
  const _ContactDetailsToggle({
    required this.title,
    required this.expanded,
    required this.onTap,
  });

  final String title;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(height: 1, color: context.appColors.textSecondary),
          ),
          Icon(
            expanded
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded,
            color: context.appColors.textSecondary,
            size: appIconSize,
          ),
        ],
      ),
    );
  }
}

class _FollowUpActionButton extends StatelessWidget {
  const _FollowUpActionButton({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.filled = false,
    this.fillColor,
    this.icon,
    this.foregroundColor,
  });

  final String label;
  final bool selected;
  final bool filled;
  final Color? fillColor;
  final IconData? icon;
  final Color? foregroundColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected || filled
            ? fillColor ?? context.appColors.brandFill
            : Colors.transparent,
        foregroundColor:
            foregroundColor ??
            (selected || filled ? Colors.white : context.appColors.textPrimary),
        disabledForegroundColor:
            foregroundColor ?? context.appColors.textPrimary,
        side: filled
            ? BorderSide.none
            : BorderSide(color: context.appColors.brand),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        minimumSize: const Size(0, 42),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: appIconSize,
              color:
                  foregroundColor ??
                  (selected || filled
                      ? Colors.white
                      : context.appColors.textPrimary),
            ),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color:
                    foregroundColor ??
                    (selected || filled
                        ? Colors.white
                        : context.appColors.textPrimary),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTypeDots extends StatelessWidget {
  const _ContactTypeDots({required this.statuses, required this.onAddTap});

  final List<ContactStatus> statuses;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    if (statuses.isEmpty) {
      return _ContactTypeAddButton(label: 'Dodaj produkt', onTap: onAddTap);
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Row(
        children: [
          for (var index = 0; index < statuses.length; index++) ...[
            if (index > 0) const SizedBox(width: 6),
            _ContactTypeChoice(type: statuses[index], selected: true),
          ],
        ],
      ),
    );
  }
}

Future<String?> _showContactTypesPicker(
  BuildContext context, {
  required String? selectedValue,
  ContactProductCategory? category,
  VoidCallback? onOpenSettings,
}) {
  return showModalBottomSheet<String?>(
    context: context,
    useSafeArea: true,
    builder: (context) {
      return ValueListenableBuilder<List<ContactStatus>>(
        valueListenable: _customContactStatusesNotifier,
        builder: (context, _, child) {
          final categories = category == null
              ? _contactProductCategories
              : [category];
          final collapsedCategories = <String>{};
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.72,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Produkt',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Zamknij',
                          onPressed: () =>
                              Navigator.of(context).pop(selectedValue),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: StatefulBuilder(
                        builder: (context, setPickerState) => ListView(
                          shrinkWrap: true,
                          children: [
                            for (
                              var categoryIndex = 0;
                              categoryIndex < categories.length;
                              categoryIndex++
                            ) ...[
                              if (categoryIndex > 0) const SizedBox(height: 12),
                              _ContactProductCategoryHeader(
                                category: categories[categoryIndex],
                                filled: true,
                                expanded: !collapsedCategories.contains(
                                  categories[categoryIndex].value,
                                ),
                                onToggle: () => setPickerState(() {
                                  final categoryValue =
                                      categories[categoryIndex].value;
                                  if (!collapsedCategories.add(categoryValue)) {
                                    collapsedCategories.remove(categoryValue);
                                  }
                                }),
                              ),
                              if (!collapsedCategories.contains(
                                categories[categoryIndex].value,
                              ))
                                for (
                                  var productIndex = 0;
                                  productIndex <
                                      categories[categoryIndex].products.length;
                                  productIndex++
                                ) ...[
                                  _EditableContactTypeListTile(
                                    type: categories[categoryIndex]
                                        .products[productIndex],
                                    selected:
                                        selectedValue ==
                                        categories[categoryIndex]
                                            .products[productIndex]
                                            .value,
                                    showRename: false,
                                    showBorder: false,
                                    onSelect: () {
                                      final type = categories[categoryIndex]
                                          .products[productIndex];
                                      Navigator.of(context).pop(
                                        selectedValue == type.value
                                            ? null
                                            : type.value,
                                      );
                                    },
                                  ),
                                  if (productIndex <
                                      categories[categoryIndex]
                                              .products
                                              .length -
                                          1)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: 4,
                                        bottom: 4,
                                      ),
                                      child: Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: context.appColors.border,
                                      ),
                                    ),
                                ],
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class _ContactTypeSelector extends StatelessWidget {
  const _ContactTypeSelector({
    required this.selectedValues,
    required this.onToggle,
    required this.onOpenSettings,
    this.closeOnSelect = false,
    this.compact = false,
  });

  final List<String> selectedValues;
  final ValueChanged<ContactStatus> onToggle;
  final VoidCallback onOpenSettings;
  final bool closeOnSelect;
  final bool compact;

  void _showTypePicker(BuildContext context) {
    var sheetSelectedValue = selectedValues.isEmpty
        ? null
        : selectedValues.first;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) {
        return ValueListenableBuilder<List<ContactStatus>>(
          valueListenable: _customContactStatusesNotifier,
          builder: (context, _, child) {
            final categories = _contactProductCategories;

            return StatefulBuilder(
              builder: (context, setSheetState) {
                return SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Produkt',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Zamknij',
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (categories.isEmpty)
                            Text(
                              'Dodaj produkty w ustawieniach.',
                              style: TextStyle(
                                color: context.appColors.textSecondary,
                              ),
                            )
                          else
                            Flexible(
                              child: ListView.separated(
                                shrinkWrap: true,
                                itemCount: categories.fold<int>(
                                  0,
                                  (count, category) =>
                                      count + 1 + category.products.length,
                                ),
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  var cursor = 0;
                                  for (final category in categories) {
                                    if (index == cursor) {
                                      return _ContactProductCategoryHeader(
                                        category: category,
                                      );
                                    }
                                    cursor++;
                                    final productIndex = index - cursor;
                                    if (productIndex >= 0 &&
                                        productIndex <
                                            category.products.length) {
                                      final type =
                                          category.products[productIndex];
                                      return _EditableContactTypeListTile(
                                        type: type,
                                        selected:
                                            sheetSelectedValue == type.value,
                                        onSelect: () {
                                          setSheetState(() {
                                            sheetSelectedValue =
                                                sheetSelectedValue == type.value
                                                ? null
                                                : type.value;
                                          });
                                          onToggle(type);
                                          if (closeOnSelect) {
                                            Navigator.of(context).pop();
                                          }
                                        },
                                      );
                                    }
                                    cursor += category.products.length;
                                  }
                                  final type = categories.first.products.first;
                                  return _EditableContactTypeListTile(
                                    type: type,
                                    selected: sheetSelectedValue == type.value,
                                    onSelect: () {
                                      setSheetState(() {
                                        sheetSelectedValue =
                                            sheetSelectedValue == type.value
                                            ? null
                                            : type.value;
                                      });
                                      onToggle(type);
                                      if (closeOnSelect) {
                                        Navigator.of(context).pop();
                                      }
                                    },
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final types = _statusesForStage('contact_type');
    final selectedTypes = [
      for (final value in selectedValues)
        for (final type in types)
          if (type.value == value) type,
    ];
    final selectedTypeCount = selectedTypes.length;

    if (compact) {
      return InkWell(
        onTap: () => _showTypePicker(context),
        child: Text(
          selectedTypes.isEmpty
              ? 'Brak'
              : selectedTypes.map((type) => type.label).join(', '),
          style: TextStyle(
            color: context.appColors.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
        ),
      );
    }

    if (types.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: context.appColors.surfaceSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: context.appColors.border),
              ),
              child: Text(
                'Bez kategorii',
                style: TextStyle(
                  color: context.appColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          if (selectedTypeCount == 0) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => _showTypePicker(context),
              child: const Text('Wybierz produkt'),
            ),
          ],
        ],
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final type in selectedTypes)
          _ContactTypeChoice(
            type: type,
            selected: true,
            onTap: () => _showTypePicker(context),
            onLongPress: () => _showTypePicker(context),
          ),
        if (selectedTypeCount == 0)
          TextButton(
            onPressed: () => _showTypePicker(context),
            child: const Text('Wybierz produkt'),
          ),
      ],
    );
  }
}

class _ContactProductCategoryHeader extends StatelessWidget {
  const _ContactProductCategoryHeader({
    required this.category,
    this.filled = false,
    this.expanded = true,
    this.onToggle,
  });

  final ContactProductCategory category;
  final bool filled;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final foreground = filled
        ? Colors.white.withValues(alpha: 0.9)
        : category.color;
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: DecoratedBox(
        key: filled
            ? ValueKey('product-category-chip-${category.value}')
            : null,
        decoration: BoxDecoration(
          color: filled ? category.color : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: filled ? 10 : 0,
            vertical: filled ? 1.5 : 0,
          ),
          child: Row(
            children: [
              Icon(category.icon, size: appIconSize, color: foreground),
              const SizedBox(width: 8),
              Text(
                category.label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (onToggle != null) ...[
                const Spacer(),
                IconButton(
                  key: ValueKey('toggle-product-category-${category.value}'),
                  tooltip: expanded ? 'Zwiń produkty' : 'Rozwiń produkty',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  onPressed: onToggle,
                  icon: Icon(
                    expanded ? Icons.keyboard_arrow_down : Icons.chevron_right,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EditableContactTypeListTile extends StatefulWidget {
  const _EditableContactTypeListTile({
    required this.type,
    required this.selected,
    required this.onSelect,
    this.showRename = true,
    this.showBorder = true,
  });

  final ContactStatus type;
  final bool selected;
  final VoidCallback onSelect;
  final bool showRename;
  final bool showBorder;

  @override
  State<_EditableContactTypeListTile> createState() =>
      _EditableContactTypeListTileState();
}

class _EditableContactTypeListTileState
    extends State<_EditableContactTypeListTile> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.type.label);
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant _EditableContactTypeListTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditing && oldWidget.type.label != widget.type.label) {
      _controller.text = widget.type.label;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startEditing() {
    setState(() {
      _isEditing = true;
      _controller.text = widget.type.label;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusNode.requestFocus();
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final nextLabel = _controller.text.trim();
    if (nextLabel.isEmpty) {
      setState(() {
        _isEditing = false;
        _controller.text = widget.type.label;
      });
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _renameContactType(widget.type, nextLabel);
      if (!mounted) return;
      setState(() {
        _isEditing = false;
        _isSaving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Nie udało się zapisać typu: $error')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: _isEditing ? null : widget.onSelect,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: widget.showBorder
                ? Border.all(
                    color: widget.selected
                        ? context.appColors.textPrimary
                        : context.appColors.borderStrong,
                  )
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: _isEditing
                    ? TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration.collapsed(
                          hintText: '',
                          filled: false,
                          fillColor: Colors.transparent,
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                        onSubmitted: (_) => _save(),
                      )
                    : Text(
                        widget.type.label,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
              if (widget.showRename)
                IconButton(
                  tooltip: _isEditing ? 'Zapisz' : 'Edytuj nazwę',
                  visualDensity: VisualDensity.compact,
                  onPressed: _isSaving
                      ? null
                      : (_isEditing ? _save : _startEditing),
                  icon: Icon(
                    _isEditing ? Icons.check : Icons.edit,
                    size: appIconSize,
                    color: _isEditing
                        ? context.appColors.textPrimary
                        : context.appColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactTypeAddButton extends StatelessWidget {
  const _ContactTypeAddButton({required this.onTap, this.label});

  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final label = this.label;

    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          width: label == null ? 32 : 70,
          height: label == null ? 30 : null,
          padding: label == null
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.appColors.surfaceSoft,
            shape: label == null ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: label == null ? null : BorderRadius.circular(999),
            border: Border.all(color: context.appColors.borderStrong),
          ),
          child: label == null
              ? Icon(
                  Icons.add,
                  size: appIconSize,
                  color: context.appColors.textSecondary,
                )
              : Text(
                  label,
                  style: TextStyle(
                    color: context.appColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}

class _ContactTypeChoice extends StatelessWidget {
  const _ContactTypeChoice({
    required this.type,
    required this.selected,
    this.onTap,
    this.onLongPress,
  });

  final ContactStatus type;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: context.appColors.surfaceSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? context.appColors.textPrimary
                : context.appColors.borderStrong,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              type.label,
              style: TextStyle(
                color: selected
                    ? context.appColors.textPrimary
                    : context.appColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<ContactStatus?> showContactStatusEditor(
  BuildContext context, {
  required String stage,
  ContactStatus? status,
}) async {
  final nameController = TextEditingController(text: status?.label ?? '');
  final itemName = stage == 'contact_type' ? 'problem' : 'status';
  final rootContext = context;
  var isSaving = false;

  final savedStatus = await showModalBottomSheet<ContactStatus>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (modalContext, setDialogState) {
          final bottom = MediaQuery.viewInsetsOf(sheetContext).bottom;
          Future<void> saveAndClose() async {
            if (isSaving) return;
            FocusScope.of(modalContext).unfocus();
            final label = nameController.text.trim();
            if (label.isEmpty) {
              ScaffoldMessenger.of(rootContext)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(content: Text('Wpisz nazwę ${itemName}u.')),
                );
              return;
            }

            setDialogState(() => isSaving = true);
            final nextStatus = ContactStatus(
              status?.value ??
                  'custom_${DateTime.now().microsecondsSinceEpoch}',
              label,
              status?.color ?? _automaticStatusColor(stage),
              stage: stage,
              isSystem: false,
            );

            final previousStatuses = [..._customContactStatusesNotifier.value];
            final statuses = [...previousStatuses];
            final index = statuses.indexWhere(
              (item) => item.value == nextStatus.value,
            );
            if (index == -1) {
              statuses.add(nextStatus);
            } else {
              statuses[index] = nextStatus;
            }

            try {
              await _saveCustomContactStatuses(statuses);
              if (!modalContext.mounted) return;
              Navigator.of(modalContext).pop(nextStatus);
              return;
            } catch (error) {
              _customContactStatusesNotifier.value = previousStatuses;
              if (rootContext.mounted) {
                ScaffoldMessenger.of(rootContext)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text('Nie udało się zapisać: $error')),
                  );
              }
            }
            if (modalContext.mounted) {
              setDialogState(() => isSaving = false);
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        status == null ? 'Dodaj $itemName' : 'Edytuj $itemName',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zamknij',
                      onPressed: () => Navigator.pop(modalContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameController,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(labelText: 'Nazwa ${itemName}u'),
                  onSubmitted: (_) => saveAndClose(),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: isSaving ? null : saveAndClose,
                  child: Text(isSaving ? 'Zapisuję...' : 'Zapisz'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
  nameController.dispose();
  if (savedStatus != null && rootContext.mounted) {
    ScaffoldMessenger.of(rootContext)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Zapisano $itemName.')));
  }

  return savedStatus;
}

class _SwipeActionButton extends StatelessWidget {
  const _SwipeActionButton({
    required this.color,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      height: 74,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPressed,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: context.appColors.onAccent, size: appIconSize),
              if (label.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.appColors.onAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SwipeDeleteActionPane extends StatelessWidget {
  const _SwipeDeleteActionPane({required this.onPressed, this.iconOpacity = 1});

  final VoidCallback onPressed;
  final double iconOpacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: 0.3,
        heightFactor: 1,
        child: Material(
          color: context.appColors.danger,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onPressed,
            child: Center(
              child: Opacity(
                opacity: iconOpacity,
                child: const Icon(
                  Icons.close,
                  color: Colors.white,
                  size: appIconSize,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<Contact?> showContactDetailsSheet(
  BuildContext context,
  Contact contact, {
  bool allowMeetingActions = true,
  bool planFollowUpOnOpen = false,
}) {
  return showModalBottomSheet<Contact>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ContactDetailsSheet(
      contact: contact,
      allowMeetingActions: allowMeetingActions,
      planFollowUpOnOpen: planFollowUpOnOpen,
    ),
  );
}

class ContactDetailsSheet extends StatefulWidget {
  const ContactDetailsSheet({
    super.key,
    required this.contact,
    this.allowMeetingActions = true,
    this.planFollowUpOnOpen = false,
  });

  final Contact contact;
  final bool allowMeetingActions;
  final bool planFollowUpOnOpen;

  @override
  State<ContactDetailsSheet> createState() => _ContactDetailsSheetState();
}

class _ContactDetailActionTile extends StatelessWidget {
  const _ContactDetailActionTile({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.muted = false,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool muted;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(58),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          foregroundColor: muted ? context.appColors.muted : null,
          side: BorderSide(color: context.appColors.border, width: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        onPressed: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: appIconSize),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(44),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        foregroundColor: muted ? context.appColors.muted : null,
        side: BorderSide(color: context.appColors.border, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: appIconSize),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _OwnedProductFieldSpec {
  const _OwnedProductFieldSpec(
    this.key,
    this.label, {
    this.options = const [],
    this.numeric = false,
  });

  final String key;
  final String label;
  final List<String> options;
  final bool numeric;
}

List<_OwnedProductFieldSpec> _ownedProductFieldSpecs(String productValue) {
  switch (productValue) {
    case 'product_photovoltaics':
      return const [
        _OwnedProductFieldSpec(
          'billing_rules',
          'System rozliczania',
          options: ['Stare zasady', 'Nowe zasady'],
        ),
        _OwnedProductFieldSpec(
          'installation_place',
          'Montaż',
          options: ['Grunt', 'Dach'],
        ),
        _OwnedProductFieldSpec(
          'installation_orientation',
          'Ułożenie instalacji',
          options: ['Wschód-zachód', 'Południowa'],
        ),
        _OwnedProductFieldSpec(
          'connection_phases',
          'Przyłącze w domu',
          options: ['Jedna faza', 'Trzy fazy'],
        ),
        _OwnedProductFieldSpec(
          'extra_electricity_payment',
          'Dopłaca do prądu?',
          options: ['Tak', 'Nie'],
        ),
        _OwnedProductFieldSpec(
          'power_kw',
          'Moc instalacji (kW)',
          numeric: true,
        ),
        _OwnedProductFieldSpec(
          'subsidy_received',
          'Otrzymana dotacja?',
          options: ['Tak', 'Nie'],
        ),
      ];
    case 'product_energy_storage':
      return const [
        _OwnedProductFieldSpec(
          'capacity_kwh',
          'Pojemność magazynu (kWh)',
          numeric: true,
        ),
        _OwnedProductFieldSpec(
          'subsidy_received',
          'Otrzymana dotacja?',
          options: ['Tak', 'Nie'],
        ),
      ];
    case 'product_heat_pump':
      return const [
        _OwnedProductFieldSpec(
          'power_kw',
          'Moc pompy ciepła (kW)',
          numeric: true,
        ),
      ];
    case 'product_supporting_benefits':
      return const [
        _OwnedProductFieldSpec(
          'has_disability_certificate',
          'Orzeczenie o niepełnosprawności?',
          options: ['Tak', 'Nie'],
        ),
        _OwnedProductFieldSpec(
          'disability_degree',
          'Stopień niepełnosprawności',
          options: ['Lekki', 'Umiarkowany', 'Ciężki'],
        ),
      ];
    default:
      return const [];
  }
}

class _ContactDetailsSheetState extends State<ContactDetailsSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _noteController;
  late final TextEditingController _taskController;
  late String _status;
  late List<String> _contactTypes;
  late List<String> _interestProductValues;
  bool _interestDirectionExpanded = false;
  late Map<String, Map<String, dynamic>> _ownedProductDetails;
  late DateTime _contactDate;
  late TimeOfDay _contactTime;
  int _contactQualityStars = 0;
  bool _isWaitingContact = false;
  String? _followUpType;
  String? _savedFollowUpType;
  DateTime? _savedFollowUpDate;
  DateTime? _contactFollowUpDate;
  bool _followUpAllDay = false;
  bool _countInStats = true;
  bool _statsCountingLocked = false;
  bool _scheduleMeetingFromContact = false;
  bool _isHomeowner = false;
  bool _isEditingDetails = false;
  bool _isSaving = false;
  Timer? _autosaveTimer;
  bool _isAutosaving = false;
  bool _isContactHistoryExpanded = true;
  bool _isContactDataExpanded = true;
  bool _isAttachmentsExpanded = true;
  bool _isHandlingAttachment = false;
  bool _isTasksExpanded = true;
  bool _isSavingTasks = false;
  final _contactDetailsSectionKey = GlobalKey();
  final bool _isQualityExpanded = true;
  final bool _legacyQualityLayoutEnabled = false;
  final bool _compactQualityLayoutEnabled = false;
  Contact? _latestSavedContact;

  Contact get contact => _latestSavedContact ?? widget.contact;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: contact.contactName);
    _phoneController = TextEditingController(text: contact.phone);
    _addressController = TextEditingController(text: contact.address);
    _noteController = TextEditingController(text: contact.note);
    _taskController = TextEditingController();
    _isHomeowner = contact.customData['homeowner'] == true;
    final initialStatus = contact.status == 'signed_contract'
        ? 'scheduled_meeting'
        : contact.status;
    final initialStage = _stageForContactStatus(initialStatus);
    final stageStatuses = _statusesForStage(initialStage);
    _status = initialStage == 'contact'
        ? 'contact'
        : stageStatuses.any((status) => status.value == initialStatus)
        ? initialStatus
        : stageStatuses.first.value;
    _contactDate =
        contact.contactDate ?? DateTime.now().add(const Duration(days: 1));
    _contactTime = _timeOfDayFromText(contact.contactTime);
    _contactQualityStars = _contactQualityStarsFromRaw(contact.contactQuality);
    _isWaitingContact = contact.contactNotification != null;
    _followUpType = contact.contactNotification == null ? null : 'contact';
    _contactFollowUpDate = contact.contactNotification;
    _followUpAllDay = contact.contactFollowUpAllDay;
    _savedFollowUpType = _followUpType;
    _savedFollowUpDate = _contactFollowUpDate;
    final knownContactTypeValues = _statusesForStage(
      'contact_type',
    ).map((type) => type.value).toSet();
    _contactTypes = _contactTypeValuesFromRaw(
      contact.contactType.isNotEmpty
          ? contact.contactType
          : contact.contactQuality,
    ).where(knownContactTypeValues.contains).toList();
    final savedInterests = contact.customData['contact_interests'];
    _interestProductValues = savedInterests is List
        ? savedInterests
              .map((value) => value.toString())
              .where((value) => value.isNotEmpty)
              .take(1)
              .toList()
        : <String>[];
    final savedOwnedDetails = contact.customData['owned_product_details'];
    _ownedProductDetails = savedOwnedDetails is Map
        ? {
            for (final entry in savedOwnedDetails.entries)
              if (entry.value is Map)
                entry.key.toString(): Map<String, dynamic>.from(
                  entry.value as Map,
                ),
          }
        : <String, Map<String, dynamic>>{};
    unawaited(_loadBusinessCardPath());
    unawaited(_loadStatsCounting());
    if (widget.planFollowUpOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_pickFollowUpDateForContact());
      });
    }
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _noteController.dispose();
    _taskController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _contactDetailsPayload() {
    final currentStage = _stageForContactStatus(_status);
    final schedulesMeeting =
        _scheduleMeetingFromContact || currentStage == 'meeting';
    final payload = <String, dynamic>{
      'contact_name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'address': _addressController.text.trim(),
      'status': schedulesMeeting
          ? (_status == 'contact' ? 'scheduled_meeting' : _status)
          : 'contact',
      'note': _noteController.text.trim(),
      'contact_date': null,
      'contact_time': null,
      'meeting_time': null,
      'contact_notification': !schedulesMeeting && _isWaitingContact
          ? (_contactFollowUpDate ??
                    contact.contactNotification ??
                    DateTime.now())
                .toIso8601String()
          : null,
      'contact_type': _contactTypes.isEmpty
          ? null
          : _contactTypeValuesToRaw(_contactTypes),
      'contact_quality': _contactQualityRawFromStars(_contactQualityStars),
    };

    if (schedulesMeeting) {
      payload.addAll({
        'contact_date': _dateOnly(_contactDate),
        'contact_time': _timeOnly(_contactTime),
        'meeting_time': _timeOnly(_contactTime),
      });
    }

    return payload;
  }

  Future<Map<String, dynamic>> _contactDetailsPayloadWithLocation(
    Map<String, dynamic> payload,
    Contact currentContact,
  ) async {
    final nextAddress = payload['address']?.toString().trim() ?? '';
    final previousAddress = currentContact.address.trim();
    final addressChanged = nextAddress != previousAddress;
    final needsLocation =
        nextAddress.isNotEmpty &&
        (addressChanged ||
            currentContact.latitude == null ||
            currentContact.longitude == null);

    if (!needsLocation) return payload;

    final locationPayload = {
      ...payload,
      'latitude': null,
      'longitude': null,
      'map_address': null,
      'geocoded_at': null,
    };

    return _withResolvedLocation(locationPayload);
  }

  Future<void> _loadStatsCounting() async {
    try {
      final eventType = _isStatsScheduledMeetingRecord(contact)
          ? 'meeting_scheduled'
          : 'contact_created';
      final data = await _supabase
          .from('contact_events')
          .select()
          .eq('contact_id', contact.id)
          .eq('event_type', eventType)
          .order('created_at', ascending: false)
          .limit(1);
      if (!mounted || data.isEmpty) return;
      final event = ContactEvent.fromMap(Map<String, dynamic>.from(data.first));
      final countsInStats = _contactEventCountsInStats(event);
      setState(() {
        _countInStats = countsInStats;
        _statsCountingLocked = countsInStats;
      });
    } catch (_) {}
  }

  void _queueContactDetailsAutosave() {
    if (!_isEditingDetails) return;
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted || !_isEditingDetails) return;
      if (_isSaving || _isAutosaving) {
        _queueContactDetailsAutosave();
        return;
      }
      unawaited(_saveContactDetailsInline(closeEditor: false));
    });
  }

  Future<void> _saveContactDetailsInline({bool closeEditor = true}) async {
    if (_isAutosaving || _isSaving) return;

    final currentContact = contact;
    final payload = await _contactDetailsPayloadWithLocation(
      _contactDetailsPayload(),
      currentContact,
    );
    final nextFollowUpDate = _isWaitingContact ? _contactFollowUpDate : null;
    final followUpChanged =
        _followUpType != _savedFollowUpType ||
        nextFollowUpDate != _savedFollowUpDate ||
        _followUpAllDay != currentContact.contactFollowUpAllDay;

    setState(() {
      _isAutosaving = true;
      _isSaving = true;
    });
    try {
      final updatedData = await _supabase
          .from('contacts')
          .update(payload)
          .eq('id', currentContact.id)
          .select()
          .single();
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      _contactsRefreshNotifier.value++;
      if (!mounted) return;
      final previousQuality = _contactQualityStarsFromRaw(
        currentContact.contactQuality,
      );
      final nextQuality = _contactQualityStarsFromRaw(
        updatedContact.contactQuality,
      );
      final qualityChanged = previousQuality != nextQuality;
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_updated',
        eventNote: qualityChanged
            ? 'Zmieniono jakość na $nextQuality ${nextQuality == 1 ? 'gwiazdkę' : 'gwiazdki'}. '
            : 'Autozapis zmian w kontakcie.',
        metadata: {
          'previous_status': currentContact.status,
          'next_status': updatedContact.status,
          'previous_quality': previousQuality,
          'next_quality': nextQuality,
          'contact_date': updatedContact.contactDate?.toIso8601String(),
          'contact_time': updatedContact.contactTime,
        },
      );
      if (!_isMeetingStatus(currentContact.status) &&
          _isMeetingStatus(updatedContact.status)) {
        await _logContactEvent(
          contact: updatedContact,
          eventType: 'meeting_scheduled',
          eventNote: 'Kontakt zmieniony w umówione spotkanie.',
          metadata: {
            'previous_status': currentContact.status,
            'next_status': updatedContact.status,
            'contact_date': updatedContact.contactDate?.toIso8601String(),
            'contact_time': updatedContact.contactTime,
            'count_in_stats': _countInStats,
          },
        );
      }
      final previousMeetingDate = currentContact.contactDate;
      final nextMeetingDate = updatedContact.contactDate;
      final meetingScheduleChanged =
          _isMeetingStatus(currentContact.status) &&
          _isMeetingStatus(updatedContact.status) &&
          (currentContact.contactTime != updatedContact.contactTime ||
              previousMeetingDate?.year != nextMeetingDate?.year ||
              previousMeetingDate?.month != nextMeetingDate?.month ||
              previousMeetingDate?.day != nextMeetingDate?.day);
      if (meetingScheduleChanged) {
        await _logContactEvent(
          contact: updatedContact,
          eventType: 'meeting_rescheduled',
          eventNote: 'Zmieniono termin umówionego spotkania.',
          metadata: {
            'previous_status': currentContact.status,
            'next_status': updatedContact.status,
            'previous_contact_date': currentContact.contactDate
                ?.toIso8601String(),
            'previous_contact_time': currentContact.contactTime,
            'contact_date': updatedContact.contactDate?.toIso8601String(),
            'contact_time': updatedContact.contactTime,
            'count_in_stats': _countInStats,
          },
        );
      }
      await _setContactStatsCounting(
        contact: updatedContact,
        countInStats: _countInStats,
      );
      if (followUpChanged &&
          updatedContact.contactNotification != null &&
          _followUpType != null) {
        final followUpDate = updatedContact.contactNotification!;
        final followUpDateLabel =
            '${_shortDate(followUpDate)} ${_weekdayName(followUpDate)}';
        await _logContactEvent(
          contact: updatedContact,
          eventType: 'contact_follow_up_scheduled',
          eventNote: 'Zaplanowano kontakt — $followUpDateLabel.',
          metadata: {
            'follow_up_type': 'contact',
            'follow_up_date': followUpDate.toIso8601String(),
            'follow_up_all_day': true,
          },
        );
      }
      _statsRefreshNotifier.value++;
      if (currentContact.status != 'signed_contract' &&
          updatedContact.status == 'signed_contract') {
        await _logContactEvent(
          contact: updatedContact,
          eventType: 'contract_signed',
          eventNote: 'Spisano umowę.',
          metadata: {
            'previous_status': currentContact.status,
            'contact_date': updatedContact.contactDate?.toIso8601String(),
            'contact_time': updatedContact.contactTime,
          },
        );
        _statsRefreshNotifier.value++;
      }
      if (!mounted) return;
      setState(() {
        _latestSavedContact = updatedContact;
        _savedFollowUpType = _followUpType;
        _savedFollowUpDate = updatedContact.contactNotification;
        if (closeEditor) _isEditingDetails = false;
        if (_countInStats) _statsCountingLocked = true;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() {
          _isAutosaving = false;
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _toggleImportantContact() async {
    if (_isSaving || _isAutosaving) return;
    final current = contact;
    setState(() => _isSaving = true);
    try {
      final row = await _supabase
          .from('contacts')
          .update({'is_important': !current.isImportant})
          .eq('id', current.id)
          .eq('agent_id', _supabase.auth.currentUser!.id)
          .select()
          .single();
      _contactsRefreshNotifier.value++;
      if (!mounted) return;
      setState(() => _latestSavedContact = Contact.fromMap(row));
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się zmienić oznaczenia kontaktu.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Map<String, dynamic> get _contactAttachments {
    final value = contact.customData['contact_attachments'];
    return value is Map ? Map<String, dynamic>.from(value) : {};
  }

  List<Map<String, dynamic>> get _contactTasks {
    final value = contact.customData['contact_tasks'];
    if (value is! List) return [];
    return value
        .whereType<Map>()
        .map((task) => Map<String, dynamic>.from(task))
        .toList();
  }

  Future<void> _saveContactTasks(
    List<Map<String, dynamic>> tasks, {
    required String successMessage,
  }) async {
    if (_isSavingTasks) return;
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    setState(() => _isSavingTasks = true);
    try {
      Map<String, dynamic>? updatedRow;
      for (var attempt = 0; attempt < 3; attempt++) {
        final row = await _supabase
            .from('contacts')
            .select('custom_data')
            .eq('id', contact.id)
            .eq('agent_id', userId)
            .single();
        final customData = row['custom_data'] is Map
            ? Map<String, dynamic>.from(row['custom_data'] as Map)
            : <String, dynamic>{};
        updatedRow = await _supabase
            .from('contacts')
            .update({
              'custom_data': {...customData, 'contact_tasks': tasks},
            })
            .eq('id', contact.id)
            .eq('agent_id', userId)
            .eq('custom_data', jsonEncode(customData))
            .select()
            .maybeSingle();
        if (updatedRow != null) break;
      }
      if (updatedRow == null) {
        throw StateError('Kontakt został zmieniony. Spróbuj ponownie.');
      }
      if (!mounted) return;
      setState(() {
        _latestSavedContact = Contact.fromMap(
          Map<String, dynamic>.from(updatedRow!),
        );
      });
      _contactsRefreshNotifier.value++;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nie udało się zapisać zadania: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingTasks = false);
    }
  }

  Future<void> _addContactTask() async {
    final title = _taskController.text.trim();
    if (title.isEmpty || _isSavingTasks) return;
    final tasks = [..._contactTasks];
    tasks.add({
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'title': title,
      'done': false,
    });
    await _saveContactTasks(tasks, successMessage: 'Dodano zadanie.');
    if (mounted) _taskController.clear();
  }

  Future<void> _editContactTask(Map<String, dynamic> task) async {
    final controller = TextEditingController(
      text: task['title']?.toString() ?? '',
    );
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edytuj zadanie'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Treść zadania'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Zapisz'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.trim().isEmpty) return;
    final tasks = _contactTasks
        .map(
          (item) => item['id'] == task['id']
              ? {...item, 'title': title.trim()}
              : item,
        )
        .toList();
    await _saveContactTasks(tasks, successMessage: 'Zmieniono zadanie.');
  }

  Future<void> _setContactTaskDone(Map<String, dynamic> task, bool done) async {
    final tasks = _contactTasks
        .map(
          (item) => item['id'] == task['id'] ? {...item, 'done': done} : item,
        )
        .toList();
    await _saveContactTasks(
      tasks,
      successMessage: done ? 'Zadanie wykonane.' : 'Przywrócono zadanie.',
    );
  }

  Future<void> _deleteContactTask(Map<String, dynamic> task) async {
    final tasks = _contactTasks
        .where((item) => item['id'] != task['id'])
        .toList();
    await _saveContactTasks(tasks, successMessage: 'Usunięto zadanie.');
  }

  Future<void> _pickContactAttachment({required bool photo}) async {
    if (_isHandlingAttachment) return;
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    setState(() => _isHandlingAttachment = true);
    String? uploadedPath;
    try {
      Uint8List bytes;
      String name;
      String contentType;
      if (photo) {
        final selected = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 78,
        );
        if (selected == null) return;
        bytes = await selected.readAsBytes();
        name = selected.name;
        contentType = selected.mimeType ?? 'image/jpeg';
        if (!{'image/jpeg', 'image/png'}.contains(contentType)) {
          throw StateError('Wybierz zdjęcie JPG lub PNG.');
        }
      } else {
        final selected = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
          withData: true,
        );
        final file = selected?.files.singleOrNull;
        if (file == null) return;
        bytes =
            file.bytes ??
            (file.path == null
                ? throw StateError('Nie można odczytać pliku.')
                : await File(file.path!).readAsBytes());
        name = file.name;
        contentType = 'application/pdf';
      }
      if (bytes.lengthInBytes > 2 * 1024 * 1024) {
        throw StateError(
          photo
              ? 'Zdjęcie po kompresji przekracza limit 2 MB. Wybierz mniejsze zdjęcie.'
              : 'Plik PDF przekracza limit 2 MB.',
        );
      }

      final key = photo ? 'photo' : 'pdf';
      final extension = photo
          ? (contentType == 'image/png' ? 'png' : 'jpg')
          : 'pdf';
      final path =
          '$userId/${contact.id}/$key-${DateTime.now().microsecondsSinceEpoch}.$extension';
      uploadedPath = path;
      await _supabase.storage
          .from('contact-attachments')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: false),
          );

      Map<String, dynamic>? updatedRow;
      String? previousPath;
      for (var attempt = 0; attempt < 3; attempt++) {
        final row = await _supabase
            .from('contacts')
            .select('custom_data')
            .eq('id', contact.id)
            .eq('agent_id', userId)
            .single();
        final customData = row['custom_data'] is Map
            ? Map<String, dynamic>.from(row['custom_data'] as Map)
            : <String, dynamic>{};
        final attachments = customData['contact_attachments'] is Map
            ? Map<String, dynamic>.from(
                customData['contact_attachments'] as Map,
              )
            : <String, dynamic>{};
        final previous = attachments[key];
        previousPath = previous is Map ? previous['path']?.toString() : null;
        attachments[key] = {
          'path': path,
          'name': name,
          'content_type': contentType,
        };
        updatedRow = await _supabase
            .from('contacts')
            .update({
              'custom_data': {
                ...customData,
                'contact_attachments': attachments,
              },
            })
            .eq('id', contact.id)
            .eq('agent_id', userId)
            .eq('custom_data', jsonEncode(customData))
            .select()
            .maybeSingle();
        if (updatedRow != null) break;
      }
      if (updatedRow == null)
        throw StateError('Nie udało się zapisać załącznika. Spróbuj ponownie.');
      final updated = Contact.fromMap(Map<String, dynamic>.from(updatedRow));
      if (mounted) setState(() => _latestSavedContact = updated);
      _contactsRefreshNotifier.value++;
      uploadedPath = null;
      if (previousPath != null && previousPath != path) {
        await _supabase.storage.from('contact-attachments').remove([
          previousPath,
        ]);
      }
    } catch (error) {
      if (uploadedPath != null) {
        try {
          await _supabase.storage.from('contact-attachments').remove([
            uploadedPath,
          ]);
        } catch (_) {}
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nie udało się dodać pliku: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isHandlingAttachment = false);
    }
  }

  Future<void> _removeContactAttachment(String key) async {
    final current = _contactAttachments[key];
    if (current is! Map) return;
    final path = current['path']?.toString();
    final userId = _supabase.auth.currentUser?.id;
    if (path == null || userId == null) return;
    setState(() => _isHandlingAttachment = true);
    try {
      final row = await _supabase
          .from('contacts')
          .select('custom_data')
          .eq('id', contact.id)
          .eq('agent_id', userId)
          .single();
      final customData = row['custom_data'] is Map
          ? Map<String, dynamic>.from(row['custom_data'] as Map)
          : <String, dynamic>{};
      final attachments = customData['contact_attachments'] is Map
          ? Map<String, dynamic>.from(customData['contact_attachments'] as Map)
          : <String, dynamic>{};
      attachments.remove(key);
      final updatedRow = await _supabase
          .from('contacts')
          .update({
            'custom_data': {...customData, 'contact_attachments': attachments},
          })
          .eq('id', contact.id)
          .eq('agent_id', userId)
          .select()
          .single();
      await _supabase.storage.from('contact-attachments').remove([path]);
      if (mounted)
        setState(
          () => _latestSavedContact = Contact.fromMap(
            Map<String, dynamic>.from(updatedRow),
          ),
        );
      _contactsRefreshNotifier.value++;
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nie udało się usunąć pliku: $error')),
        );
    } finally {
      if (mounted) setState(() => _isHandlingAttachment = false);
    }
  }

  Future<void> _showContactPhoto(String path) async {
    final bytes = await _supabase.storage
        .from('contact-attachments')
        .download(path);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: InteractiveViewer(
          child: Image.memory(bytes, fit: BoxFit.contain),
        ),
      ),
    );
  }

  Future<void> _shareContactPdf(String path, String name) async {
    final bytes = await _supabase.storage
        .from('contact-attachments')
        .download(path);
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path, mimeType: 'application/pdf')]);
  }

  Future<void> _handleContactMenu(String action) async {
    if (action == 'route_plan') {
      final navigation = _BottomNavController.maybeOf(context);
      Navigator.of(context).pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        navigation?.jumpTo(3);
      });
      return;
    }
    if (action == 'archive') {
      final reasonController = TextEditingController();
      final reason = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Dodaj do archiwum'),
          content: TextField(
            controller: reasonController,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Powód'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Anuluj'),
            ),
            FilledButton(
              onPressed: () {
                final value = reasonController.text.trim();
                if (value.isNotEmpty) Navigator.pop(dialogContext, value);
              },
              child: const Text('Dodaj do archiwum'),
            ),
          ],
        ),
      );
      reasonController.dispose();
      if (reason == null || !mounted) return;

      setState(() => _isSaving = true);
      try {
        final archivedAt = DateTime.now().toIso8601String();
        await _supabase
            .from('contacts')
            .update({'archived_at': archivedAt})
            .eq('id', contact.id)
            .eq('agent_id', _supabase.auth.currentUser!.id);
        await _supabase.from('contact_events').insert({
          'agent_id': _supabase.auth.currentUser!.id,
          'contact_id': contact.id,
          'event_type': 'contact_archived',
          'event_note': 'Dodano kontakt do archiwum.',
          'metadata': {'reason': reason, 'archived_at': archivedAt},
        });
        _contactsRefreshNotifier.value++;
        if (mounted) Navigator.of(context).pop();
      } catch (_) {
        try {
          await _supabase
              .from('contacts')
              .update({'archived_at': null})
              .eq('id', contact.id);
        } catch (_) {}
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Nie udało się zarchiwizować kontaktu.'),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Usunąć kontakt na zawsze?'),
        content: const Text(
          'Historia zostanie usunięta. Statystyki pozostaną bez zmian.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.appColors.dangerFill,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await _deleteContactPreservingStatistics(contact.id);
      _notifyContactDeleted(contact.id);
      _contactsRefreshNotifier.value++;
      _statsRefreshNotifier.value++;
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nie udało się usunąć kontaktu: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _updateContact(
    Map<String, dynamic> payload, {
    String eventType = 'contact_updated',
    String eventNote = 'Zaktualizowano kontakt.',
    Map<String, dynamic> eventMetadata = const {},
  }) async {
    if (_isSaving) return;

    setState(() => _isSaving = true);
    try {
      final updatedData = await _supabase
          .from('contacts')
          .update(payload)
          .eq('id', contact.id)
          .select()
          .single();
      if (!mounted) return;
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: eventType,
        eventNote: eventNote,
        metadata: {
          'previous_status': contact.status,
          'next_status': updatedContact.status,
          'contact_date': updatedContact.contactDate?.toIso8601String(),
          'contact_time': updatedContact.contactTime,
          ...eventMetadata,
        },
      );
      if (eventType != 'contract_signed' &&
          contact.status != 'signed_contract' &&
          updatedContact.status == 'signed_contract') {
        await _logContactEvent(
          contact: updatedContact,
          eventType: 'contract_signed',
          eventNote: 'Spisano umowę.',
          metadata: {
            'previous_status': contact.status,
            'contact_date': updatedContact.contactDate?.toIso8601String(),
            'contact_time': updatedContact.contactTime,
          },
        );
        _statsRefreshNotifier.value++;
      }
      if (!mounted) return;
      Navigator.of(context).pop(updatedContact);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kontakt został zaktualizowany.')),
      );
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _changeContactQualityStars(int value) async {
    if (!_isEditingDetails) return;
    final safeValue = value.clamp(0, _maxContactQualityStars);
    setState(() => _contactQualityStars = safeValue);
  }

  void _changeScheduleMeetingFromContact(bool value) {
    if (!_isEditingDetails) return;
    setState(() {
      _scheduleMeetingFromContact = value;
      if (value) _countInStats = true;
    });
  }

  Future<void> _toggleScheduledContact() async {
    if (_isWaitingContact) {
      setState(() {
        _followUpType = null;
        _isWaitingContact = false;
        _contactFollowUpDate = null;
        _followUpAllDay = false;
      });
      await _saveContactDetailsInline();
      return;
    }
    setState(() {
      _followUpType = 'contact';
      _isWaitingContact = true;
      _scheduleMeetingFromContact = false;
      _followUpAllDay = true;
    });
    await _pickFollowUpDateForContact();
  }

  Future<void> _pickFollowUpDateForContact() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final storedDate = _contactFollowUpDate;
    final initialDate = storedDate == null || storedDate.isBefore(today)
        ? today.add(const Duration(days: 1))
        : storedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
    );
    if (picked == null) return;
    setState(() {
      _isWaitingContact = true;
      _followUpType = 'contact';
      _followUpAllDay = true;
      _contactFollowUpDate = DateTime(picked.year, picked.month, picked.day);
    });
    await _saveContactDetailsInline();
  }

  Future<void> _toggleScheduleMeetingFromContact() async {
    if (_scheduleMeetingFromContact) {
      setState(() {
        _scheduleMeetingFromContact = false;
        _countInStats = false;
        _contactDate = DateTime.now().add(const Duration(days: 1));
        _contactTime = const TimeOfDay(hour: 18, minute: 0);
      });
      await _saveContactDetailsInline();
      return;
    }
    setState(() {
      _scheduleMeetingFromContact = true;
      _isWaitingContact = false;
      _followUpType = null;
      _contactFollowUpDate = null;
      _countInStats = true;
    });
    await _pickMeetingScheduleForContact();
  }

  Future<void> _pickMeetingScheduleForContact() async {
    await _pickContactDate();
    if (!mounted) return;
    await _pickContactTime();
    if (!mounted) return;
    await _saveContactDetailsInline();
  }

  Future<void> _postponeMeeting() async {
    final shouldRescheduleMeeting = await _askPostponedMode();
    if (!mounted || shouldRescheduleMeeting == null) return;
    final date = shouldRescheduleMeeting
        ? await _askPostponedDate(contact)
        : await _askFollowUpDate();
    if (!mounted || date == null) return;

    if (!shouldRescheduleMeeting) {
      await _updateContact(
        {
          'status': 'contact',
          'contact_date': null,
          'contact_time': null,
          'meeting_time': null,
          'contact_notification': _dateOnly(date),
          'note': _mergeNote(
            'Zaplanowany kontakt na ${_shortDate(date)} ${_weekdayName(date)}.',
          ),
        },
        eventType: 'contact_follow_up_scheduled',
        eventNote: 'Zaplanowano ponowny kontakt.',
        eventMetadata: {
          'follow_up_date': _dateOnly(date),
          if (contact.contactDate != null)
            'previous_contact_date': _dateOnly(contact.contactDate!),
        },
      );
      return;
    }

    final postponedTime = TimeOfDay(hour: date.hour, minute: date.minute);
    await _updateContact(
      {
        'status': 'scheduled_meeting',
        'contact_date': _dateOnly(date),
        'contact_time': _timeOnly(postponedTime),
        'meeting_time': _timeOnly(postponedTime),
        'contact_quality': _contactQualityRawFromStars(_contactQualityStars),
        'contact_notification': null,
        'note': _mergeNote(
          'Przełożone na ${_shortDate(date)} ${_weekdayName(date)} o ${_timeOnly(postponedTime).substring(0, 5)}.',
        ),
      },
      eventType: 'meeting_rescheduled',
      eventNote: 'Spotkanie przełożone na ${_shortDate(date)}.',
      eventMetadata: {
        'contact_date': _dateOnly(date),
        if (contact.contactDate != null)
          'previous_contact_date': _dateOnly(contact.contactDate!),
        'contact_time': _timeOnly(postponedTime),
      },
    );
  }

  Future<DateTime?> _askPostponedDate(Contact contact) {
    return _askPostponedDateTime(context, contact);
  }

  Future<bool?> _askPostponedMode() {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Co chcesz przełożyć?'),
        content: const Text(
          'Wybierz, czy ustalasz nowe spotkanie, czy tylko termin ponownego kontaktu.',
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Kontakt'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Spotkanie'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<DateTime?> _askFollowUpDate() async {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final initialDate =
        contact.contactNotification ?? todayOnly.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: todayOnly,
      lastDate: todayOnly.add(const Duration(days: 730)),
    );
    if (picked == null) return null;
    return DateTime(picked.year, picked.month, picked.day);
  }

  Future<void> _finishNotSold() async {
    final updatedContact = await _finishNotSoldMeetingFromDashboard(
      context,
      contact,
    );
    if (!mounted) return;
    Navigator.of(context).pop(updatedContact);
  }

  Future<void> _finishMissedMeeting() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Czy aby na pewno?'),
        content: Text(
          'Kontakt można przywrócić z zakładki Ustawienia → Archiwum w ciągu 30 dni od zmiany statusu.',
          style: TextStyle(
            color: context.appColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tak'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await _updateContact(
      {
        'status': 'meeting_done',
        'meeting_result': 'missed',
        'not_interested_reason': 'Nieodbyte',
        'contact_notification': null,
        'archived_at': DateTime.now().toIso8601String(),
        'note': _mergeNote('Wynik spotkania: nieodbyte.'),
      },
      eventType: 'meeting_missed',
      eventNote: 'Spotkanie nieodbyte.',
      eventMetadata: {'reason': _noteController.text.trim()},
    );
  }

  Future<void> _finishSignedContract() async {
    setState(() => _isSaving = true);
    try {
      final updatedContact = await _recordSignedContract(contact);
      if (!mounted) return;
      Navigator.of(context).pop(updatedContact);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Umowa została zapisana.')));
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _mergeNote(String _) {
    return _noteController.text.trim();
  }

  TimeOfDay _timeOfDayFromText(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return const TimeOfDay(hour: 18, minute: 0);
    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 18,
      minute: int.tryParse(parts[1]) ?? 0,
    );
  }

  Future<void> _pickContactDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _contactDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() => _contactDate = picked);
  }

  Future<void> _pickContactTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _contactTime,
    );
    if (picked == null) return;
    setState(() => _contactTime = picked);
  }

  Future<void> _toggleContactType(ContactStatus type) async {
    if (_isSaving) return;
    final nextTypes = [..._contactTypes];
    if (nextTypes.contains(type.value)) {
      nextTypes.remove(type.value);
    } else {
      nextTypes.add(type.value);
    }
    if (_stageForContactStatus(_status) == 'meeting') {
      if (_isEditingDetails) {
        setState(() => _contactTypes = nextTypes);
        _queueContactDetailsAutosave();
      }
      return;
    }
    final saved = await _saveContactField(
      'contact_type',
      nextTypes.isEmpty ? null : _contactTypeValuesToRaw(nextTypes),
      'Posiadany produkt',
    );
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nie udało się zapisać produktu. Spróbuj ponownie.'),
        ),
      );
    }
  }

  Future<bool> _saveContactField(
    String field,
    String? value,
    String label,
  ) async {
    if (_isSaving) return false;
    final current = contact;
    setState(() => _isSaving = true);
    try {
      final payload = field == 'address'
          ? await _contactDetailsPayloadWithLocation({field: value}, current)
          : <String, dynamic>{field: value};
      final row = await _supabase
          .from('contacts')
          .update(payload)
          .eq('id', current.id)
          .eq('agent_id', _supabase.auth.currentUser!.id)
          .select()
          .single();
      final updated = Contact.fromMap(Map<String, dynamic>.from(row));
      _contactsRefreshNotifier.value++;
      await _logContactEvent(
        contact: updated,
        eventType: field == 'contact_type'
            ? 'contact_type_changed'
            : 'contact_updated',
        eventNote: 'Zmieniono: $label.',
        metadata: {'field': field},
      );
      if (!mounted) return true;
      setState(() {
        _latestSavedContact = updated;
        if (field == 'contact_name') _nameController.text = updated.contactName;
        if (field == 'phone') _phoneController.text = updated.phone;
        if (field == 'address') _addressController.text = updated.address;
        if (field == 'note') _noteController.text = updated.note;
        if (field == 'contact_type') {
          _contactTypes = _contactTypeValuesFromRaw(updated.contactType);
        }
      });
      return true;
    } catch (_) {
      return false;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _setMultiStageLabel(bool selected) async {
    if (_isSaving) return;
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    setState(() => _isSaving = true);
    try {
      Map<String, dynamic>? updatedRow;
      for (var attempt = 0; attempt < 3; attempt++) {
        final row = await _supabase
            .from('contacts')
            .select('custom_data')
            .eq('id', contact.id)
            .eq('agent_id', userId)
            .single();
        final customData = row['custom_data'] is Map
            ? Map<String, dynamic>.from(row['custom_data'] as Map)
            : <String, dynamic>{};
        final labels = customData['contact_labels'] is List
            ? List<dynamic>.from(customData['contact_labels'] as List)
            : <dynamic>[];
        labels.removeWhere((label) => label == _multiStageContactLabel);
        if (selected) labels.add(_multiStageContactLabel);
        updatedRow = await _supabase
            .from('contacts')
            .update({
              'custom_data': {...customData, 'contact_labels': labels},
            })
            .eq('id', contact.id)
            .eq('agent_id', userId)
            .eq('custom_data', jsonEncode(customData))
            .select()
            .maybeSingle();
        if (updatedRow != null) break;
      }
      if (updatedRow == null) throw StateError('Kontakt został zmieniony.');
      final updated = Contact.fromMap(updatedRow);
      _contactsRefreshNotifier.value++;
      if (mounted) setState(() => _latestSavedContact = updated);
      await _logContactEvent(
        contact: updated,
        eventType: 'contact_updated',
        eventNote: selected
            ? 'Dodano etykietę: $_multiStageContactLabel.'
            : 'Usunięto etykietę: $_multiStageContactLabel.',
        metadata: {
          'field': 'contact_labels',
          'value': updated.customData['contact_labels'],
        },
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się zapisać etykiety.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _setHomeowner(bool value) async {
    if (_isSaving || value == _isHomeowner) return;
    final current = contact;
    setState(() => _isSaving = true);
    try {
      final row = await _supabase
          .from('contacts')
          .update({
            'custom_data': {...current.customData, 'homeowner': value},
          })
          .eq('id', current.id)
          .eq('agent_id', _supabase.auth.currentUser!.id)
          .select()
          .single();
      final updated = Contact.fromMap(Map<String, dynamic>.from(row));
      await _logContactEvent(
        contact: updated,
        eventType: 'contact_updated',
        eventNote: value
            ? 'Oznaczono, że klient jest właścicielem domu.'
            : 'Odznaczono właściciela domu.',
        metadata: {'field': 'homeowner', 'value': value},
      );
      _contactsRefreshNotifier.value++;
      if (!mounted) return;
      setState(() {
        _latestSavedContact = updated;
        _isHomeowner = value;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Nie udało się zapisać wyboru.')),
          );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _inlineContactField(
    String field,
    String label,
    String value,
    String placeholder, {
    String? displayValue,
    TextInputType? keyboardType,
    bool multiline = false,
    bool green = false,
  }) {
    return ContactInlineField(
      key: ValueKey('contact-field-$field'),
      label: label,
      value: value,
      displayValue: displayValue,
      placeholder: placeholder,
      keyboardType: keyboardType,
      multiline: multiline,
      enabled: !_isSaving,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: green ? context.appColors.brand : context.appColors.textPrimary,
      ),
      onSave: (value) => _saveContactField(field, value, label),
    );
  }

  Widget _ownedProductsSummary() {
    final statuses = _statusesForStage('contact_type');
    final selected = [
      for (final value in _contactTypes)
        for (final status in statuses)
          if (status.value == value) status,
    ];
    if (selected.isEmpty) {
      return Text(
        'Posiadany produkt',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: context.appColors.textPrimary,
        ),
      );
    }
    return Text(
      selected.map((product) => product.label).join(', '),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: context.appColors.textPrimary,
      ),
    );
  }

  void _pickOwnedProduct() {
    if (_isSaving) return;
    unawaited(_showOwnedProductFlow());
  }

  Future<bool> _assignOwnedProduct(ContactStatus product) async {
    if (_contactTypes.contains(product.value)) return true;
    final nextProducts = [..._contactTypes, product.value];
    return _saveContactField(
      'contact_type',
      _contactTypeValuesToRaw(nextProducts),
      'Posiadany produkt',
    );
  }

  Future<bool> _removeOwnedProduct(ContactStatus product) async {
    if (!_contactTypes.contains(product.value)) return true;
    final nextProducts = _contactTypes
        .where((value) => value != product.value)
        .toList();
    return _saveContactField(
      'contact_type',
      nextProducts.isEmpty ? null : _contactTypeValuesToRaw(nextProducts),
      'Posiadany produkt',
    );
  }

  Future<void> _showOwnedProductFlow({ContactStatus? initialProduct}) async {
    if (_isSaving) return;
    ContactStatus? selectedProduct = initialProduct;
    var isSelectingProduct = false;
    var details = selectedProduct == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(
            _ownedProductDetails[selectedProduct.value] ?? const {},
          );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final fields = selectedProduct == null
              ? const <_OwnedProductFieldSpec>[]
              : _ownedProductFieldSpecs(selectedProduct!.value);
          final detailsHeight = MediaQuery.sizeOf(sheetContext).height * 0.76;

          Widget fieldControl(_OwnedProductFieldSpec field) {
            if (field.options.isNotEmpty) {
              final selected = details[field.key] as String?;
              return DropdownButtonFormField<String>(
                initialValue: field.options.contains(selected)
                    ? selected
                    : null,
                decoration: InputDecoration(labelText: field.label),
                items: [
                  for (final option in field.options)
                    DropdownMenuItem(value: option, child: Text(option)),
                ],
                onChanged: (value) => setSheetState(() {
                  if (value == null) {
                    details.remove(field.key);
                  } else {
                    details[field.key] = value;
                  }
                  if (field.key == 'has_disability_certificate' &&
                      value != 'Tak') {
                    details.remove('disability_degree');
                  }
                }),
              );
            }
            return TextFormField(
              key: ValueKey('${selectedProduct!.value}-${field.key}'),
              initialValue: details[field.key]?.toString() ?? '',
              keyboardType: field.numeric
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : TextInputType.text,
              decoration: InputDecoration(labelText: field.label),
              onChanged: (value) => setSheetState(() {
                if (value.trim().isEmpty) {
                  details.remove(field.key);
                } else {
                  details[field.key] = value.trim();
                }
              }),
            );
          }

          Future<void> chooseProduct(ContactStatus product) async {
            if (_isSaving || isSelectingProduct) return;
            setSheetState(() => isSelectingProduct = true);
            try {
              final assigned = _contactTypes.contains(product.value)
                  ? true
                  : await _assignOwnedProduct(product);
              if (!sheetContext.mounted || !assigned) return;
              setSheetState(() {
                selectedProduct = product;
                details = Map<String, dynamic>.from(
                  _ownedProductDetails[product.value] ?? const {},
                );
              });
            } finally {
              if (sheetContext.mounted) {
                setSheetState(() => isSelectingProduct = false);
              }
            }
          }

          Future<void> removeProduct(ContactStatus product) async {
            if (_isSaving || isSelectingProduct) return;
            setSheetState(() => isSelectingProduct = true);
            try {
              await _removeOwnedProduct(product);
            } finally {
              if (sheetContext.mounted) {
                setSheetState(() => isSelectingProduct = false);
              }
            }
          }

          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
              ),
              child: SizedBox(
                height: detailsHeight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            selectedProduct?.label ?? 'Posiadany produkt',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Pomiń'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (isSelectingProduct)
                      const LinearProgressIndicator(minHeight: 2),
                    if (selectedProduct == null)
                      Expanded(
                        child: ListView(
                          children: [
                            for (final category
                                in _contactProductCategories) ...[
                              _ContactProductCategoryHeader(category: category),
                              const SizedBox(height: 8),
                              for (final product in category.products) ...[
                                _EditableContactTypeListTile(
                                  type: product,
                                  selected: _contactTypes.contains(
                                    product.value,
                                  ),
                                  showRename: false,
                                  onSelect: () {
                                    if (isSelectingProduct) return;
                                    if (_contactTypes.contains(product.value)) {
                                      unawaited(removeProduct(product));
                                    } else {
                                      unawaited(chooseProduct(product));
                                    }
                                  },
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],
                          ],
                        ),
                      )
                    else ...[
                      if (fields.isEmpty)
                        Expanded(
                          child: Center(
                            child: Text(
                              'Brak dodatkowych informacji do uzupełnienia.',
                              style: TextStyle(
                                color: context.appColors.textSecondary,
                              ),
                            ),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView(
                            children: [
                              for (final field in fields)
                                if (field.key != 'disability_degree' ||
                                    details['has_disability_certificate'] ==
                                        'Tak') ...[
                                  fieldControl(field),
                                  const SizedBox(height: 8),
                                ],
                            ],
                          ),
                        ),
                      if (fields.isNotEmpty)
                        FilledButton.icon(
                          onPressed: _isSaving
                              ? null
                              : () => unawaited(
                                  _saveOwnedProductDetails(
                                    selectedProduct!,
                                    details,
                                  ),
                                ),
                          icon: const Icon(Icons.check),
                          label: const Text('Zapisz informacje'),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _saveOwnedProductDetails(
    ContactStatus product,
    Map<String, dynamic> details,
  ) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      Map<String, dynamic>? updatedRow;
      for (var attempt = 0; attempt < 3; attempt++) {
        final currentRow = await _supabase
            .from('contacts')
            .select('custom_data')
            .eq('id', contact.id)
            .eq('agent_id', _supabase.auth.currentUser!.id)
            .single();
        final currentCustomData = currentRow['custom_data'] is Map
            ? Map<String, dynamic>.from(currentRow['custom_data'] as Map)
            : <String, dynamic>{};
        final currentOwnedDetails =
            currentCustomData['owned_product_details'] is Map
            ? Map<String, dynamic>.from(
                currentCustomData['owned_product_details'] as Map,
              )
            : <String, dynamic>{};
        currentOwnedDetails[product.value] = Map<String, dynamic>.from(details);
        final nextCustomData = {
          ...currentCustomData,
          'owned_product_details': currentOwnedDetails,
        };
        updatedRow = await _supabase
            .from('contacts')
            .update({'custom_data': nextCustomData})
            .eq('id', contact.id)
            .eq('agent_id', _supabase.auth.currentUser!.id)
            .eq('custom_data', jsonEncode(currentCustomData))
            .select()
            .maybeSingle();
        if (updatedRow != null) break;
      }
      if (updatedRow == null) {
        throw StateError('Kontakt został zmieniony. Spróbuj ponownie.');
      }
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedRow),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_updated',
        eventNote: 'Zapisano informacje o produkcie: ${product.label}.',
        metadata: {
          'field': 'owned_product_details',
          'product': product.value,
          'details': details,
        },
      );
      if (!mounted) return;
      setState(() {
        _latestSavedContact = updatedContact;
        _ownedProductDetails = {
          ..._ownedProductDetails,
          product.value: Map<String, dynamic>.from(details),
        };
      });
      _contactsRefreshNotifier.value++;
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Nie udało się zapisać informacji: $error')),
          );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _contactTypeDetailsLabel() {
    final types = _statusesForStage('contact_type');
    final selectedLabels = _contactTypes
        .map((value) {
          for (final type in types) {
            if (type.value == value) return type.label;
          }
          return '';
        })
        .where((label) => label.trim().isNotEmpty);
    return selectedLabels.isEmpty ? 'Brak' : selectedLabels.join(', ');
  }

  String _interestProductsLabel() {
    final labels = _interestProductValues.map(
      (value) =>
          _conversationDirectionOptions
              .where((direction) => direction.value == value)
              .map((direction) => direction.label)
              .firstOrNull ??
          value,
    );
    return labels.isEmpty ? 'Kierunek rozmowy' : labels.join(', ');
  }

  Future<void> _saveInterestDirection(String? selectedDirection) async {
    if (_isSaving || _isAutosaving) return;
    final selectedValues = selectedDirection == null
        ? <String>[]
        : <String>[selectedDirection];
    if (!mounted || listEquals(selectedValues, _interestProductValues)) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      Map<String, dynamic>? updatedRow;
      for (var attempt = 0; attempt < 3; attempt++) {
        final currentRow = await _supabase
            .from('contacts')
            .select('custom_data')
            .eq('id', contact.id)
            .eq('agent_id', _supabase.auth.currentUser!.id)
            .single();
        final currentCustomData = currentRow['custom_data'] is Map
            ? Map<String, dynamic>.from(currentRow['custom_data'] as Map)
            : <String, dynamic>{};
        final nextCustomData = {
          ...currentCustomData,
          'contact_interests': selectedValues,
        };
        updatedRow = await _supabase
            .from('contacts')
            .update({'custom_data': nextCustomData})
            .eq('id', contact.id)
            .eq('agent_id', _supabase.auth.currentUser!.id)
            .eq('custom_data', jsonEncode(currentCustomData))
            .select()
            .maybeSingle();
        if (updatedRow != null) break;
      }
      if (updatedRow == null) {
        throw StateError('Kontakt został zmieniony. Spróbuj ponownie.');
      }
      final previousValues = List<String>.from(_interestProductValues);
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedRow),
      );
      _contactsRefreshNotifier.value++;
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_updated',
        eventNote: 'Zmieniono kierunek rozmowy.',
        metadata: {
          'field': 'contact_interests',
          'previous_values': previousValues,
          'values': selectedValues,
        },
      );
      if (!mounted) return;
      setState(() {
        _latestSavedContact = updatedContact;
        _interestProductValues = selectedValues;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Nie udało się zapisać zainteresowania: $error'),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _formatDetailsDate(DateTime? date) {
    if (date == null) return 'Brak';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  Future<void> _saveAndCloseFromSwipe() async {
    if (_isSaving) return;
    if (_isEditingDetails) {
      await _saveContactDetailsInline();
    }
    if (!mounted) return;
    Navigator.of(context).pop(_latestSavedContact);
  }

  void _showMeetingDetails() {
    setState(() => _isContactDataExpanded = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sectionContext = _contactDetailsSectionKey.currentContext;
      if (sectionContext != null) {
        Scrollable.ensureVisible(
          sectionContext,
          duration: const Duration(milliseconds: 250),
          alignment: 0.1,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final isMeeting = _stageForContactStatus(_status) == 'meeting';
    final hasScheduledMeeting =
        isMeeting && _status != 'meeting_done' && _status != 'signed_contract';
    final showBottomAction = !isMeeting || hasScheduledMeeting;

    return WillPopScope(
      onWillPop: () async {
        if (_isSaving) return false;
        if (_isEditingDetails) {
          await _saveContactDetailsInline();
        }
        return true;
      },
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.84,
        child: LayoutBuilder(
          builder: (context, sheetConstraints) => Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 24),
                child: NotificationListener<OverscrollNotification>(
                  onNotification: (notification) {
                    if (notification.overscroll < -24 && !_isSaving) {
                      unawaited(_saveAndCloseFromSwipe());
                      return true;
                    }
                    return false;
                  },
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: showBottomAction
                          ? 80 + MediaQuery.paddingOf(context).bottom
                          : 0,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Padding(
                                  padding: EdgeInsets.zero,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _nameController.text.trim().isEmpty
                                              ? 'Bez nazwy'
                                              : _nameController.text.trim(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      if (!isMeeting)
                                        PopupMenuButton<String>(
                                          tooltip: 'Więcej opcji',
                                          enabled: !_isSaving,
                                          onSelected: _handleContactMenu,
                                          itemBuilder: (context) => const [
                                            PopupMenuItem(
                                              value: 'route_plan',
                                              child: Row(
                                                children: [
                                                  Icon(Icons.arrow_forward),
                                                  SizedBox(width: 10),
                                                  Text('Zaplanuj trasę'),
                                                ],
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: Row(
                                                children: [
                                                  Icon(Icons.delete_outline),
                                                  SizedBox(width: 10),
                                                  Text('Usuń'),
                                                ],
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'archive',
                                              child: Row(
                                                children: [
                                                  Icon(Icons.archive_outlined),
                                                  SizedBox(width: 10),
                                                  Text('Dodaj do archiwum'),
                                                ],
                                              ),
                                            ),
                                          ],
                                          child: const SizedBox(
                                            width: 40,
                                            height: 40,
                                            child: Icon(Icons.more_vert),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (isMeeting)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (isMeeting &&
                                      isStreetViewPilotContact(contact))
                                    IconButton(
                                      tooltip: 'Otwórz Street View',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.location_on_outlined,
                                        size: appIconSize,
                                      ),
                                      onPressed: () => _openContactStreetView(
                                        context,
                                        contact,
                                      ),
                                    ),
                                  if (isMeeting)
                                    AnimatedBuilder(
                                      animation: Listenable.merge([
                                        _phoneController,
                                        _businessCardPathNotifier,
                                      ]),
                                      builder: (context, _) {
                                        final phone = _phoneController.text
                                            .trim();
                                        final hasBusinessCard =
                                            _businessCardPathNotifier
                                                .value
                                                ?.isNotEmpty ??
                                            false;
                                        return IconButton(
                                          tooltip: 'Wizytówka',
                                          onPressed: _isSaving || phone.isEmpty
                                              ? null
                                              : () => _sendBusinessCard(
                                                  context,
                                                  phone: phone,
                                                ),
                                          icon: Icon(
                                            Icons.badge_outlined,
                                            color: hasBusinessCard
                                                ? context.appColors.brand
                                                : context
                                                      .appColors
                                                      .textSecondary,
                                          ),
                                        );
                                      },
                                    ),
                                  if (isMeeting)
                                    IconButton(
                                      tooltip: _isEditingDetails
                                          ? 'Zapisz'
                                          : 'Edytuj',
                                      onPressed: _isSaving
                                          ? null
                                          : () {
                                              if (_isEditingDetails) {
                                                unawaited(
                                                  _saveContactDetailsInline(),
                                                );
                                              } else {
                                                setState(() {
                                                  _isEditingDetails = true;
                                                  _isContactDataExpanded = true;
                                                });
                                              }
                                            },
                                      icon: Icon(
                                        _isEditingDetails
                                            ? Icons.check
                                            : Icons.edit,
                                        color: context.appColors.textPrimary,
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        if (!isMeeting)
                          ValueListenableBuilder<String?>(
                            valueListenable: _businessCardPathNotifier,
                            builder: (context, businessCardPath, _) {
                              final hasBusinessCard =
                                  businessCardPath != null &&
                                  businessCardPath.isNotEmpty;
                              return AnimatedBuilder(
                                animation: Listenable.merge([
                                  _phoneController,
                                  _addressController,
                                ]),
                                builder: (context, _) {
                                  final phone = _phoneController.text.trim();
                                  final address = _addressController.text
                                      .trim();
                                  return Row(
                                    children: [
                                      Expanded(
                                        child: _ContactDetailActionTile(
                                          compact: true,
                                          icon: Icons.home,
                                          label: 'Podjedź',
                                          onPressed: address.isEmpty
                                              ? null
                                              : () =>
                                                    _openMap(context, address),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _ContactDetailActionTile(
                                          compact: true,
                                          icon: Icons.badge_outlined,
                                          label: 'Wyślij\nwizytówkę',
                                          onPressed: phone.isEmpty
                                              ? null
                                              : () => _sendBusinessCard(
                                                  context,
                                                  phone: phone,
                                                ),
                                          muted: !hasBusinessCard,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _ContactDetailActionTile(
                                          compact: true,
                                          icon: Icons.sms_outlined,
                                          label: 'Wyślij SMS',
                                          onPressed: phone.isEmpty
                                              ? null
                                              : () => _sendSms(context, phone),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                          ),
                        SizedBox(height: isMeeting ? 2 : 15),
                        if (!isMeeting) ...[
                          _ContactDetailsInfoRow(
                            label: 'Nr telefonu',
                            icon: Icons.phone_outlined,
                            contentMinHeight: 40,
                            value: _phoneController.text,
                            child: _inlineContactField(
                              'phone',
                              'Nr telefonu',
                              _phoneController.text,
                              'Dodaj telefon',
                              keyboardType: TextInputType.phone,
                            ),
                          ),
                          _ContactDetailsInfoRow(
                            label: 'Adres',
                            icon: Icons.location_on_outlined,
                            contentMinHeight: 40,
                            value: _formatAddressLabel(
                              address: _addressController.text,
                              mapAddress: contact.mapAddress,
                            ),
                            child: _inlineContactField(
                              'address',
                              'Adres',
                              _addressController.text,
                              'Dodaj adres',
                              displayValue:
                                  _addressController.text.trim().isEmpty &&
                                      (contact.mapAddress?.trim().isEmpty ??
                                          true)
                                  ? ''
                                  : _formatAddressLabel(
                                      address: _addressController.text,
                                      mapAddress: contact.mapAddress,
                                    ),
                              multiline: true,
                            ),
                          ),
                          _ContactDetailsInfoRow(
                            label: 'Opis kontaktu',
                            icon: Icons.description,
                            contentMinHeight: 40,
                            value: _noteController.text,
                            child: _inlineContactField(
                              'note',
                              'Opis kontaktu',
                              _noteController.text,
                              'Dodaj opis',
                              multiline: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        KeyedSubtree(
                          key: _contactDetailsSectionKey,
                          child: _ContactDetailsToggle(
                            title: 'Szczegóły o kontakcie',
                            expanded: _isContactDataExpanded,
                            onTap: () => setState(() {
                              _isContactDataExpanded = !_isContactDataExpanded;
                            }),
                          ),
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeInOut,
                          alignment: Alignment.topCenter,
                          clipBehavior: Clip.hardEdge,
                          child: _isContactDataExpanded
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const SizedBox(height: 6),
                                    if (!_hasMultiStageLabel(contact))
                                      _ContactDetailsInfoRow(
                                        label: 'Etykieta',
                                        icon: Icons.label_outline,
                                        hideLeading: true,
                                        contentMinHeight: 40,
                                        value: '',
                                        child: PopupMenuButton<String>(
                                          tooltip: 'Dodaj etykietę',
                                          enabled: !_isSaving,
                                          onSelected: (_) =>
                                              _setMultiStageLabel(true),
                                          itemBuilder: (context) => const [
                                            PopupMenuItem<String>(
                                              value: _multiStageContactLabel,
                                              child: Text(
                                                'Klient kilkuetapowy',
                                              ),
                                            ),
                                          ],
                                          child: SizedBox(
                                            height: 40,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  'Dodaj etykietę',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    height: 1.3,
                                                    color: context
                                                        .appColors
                                                        .textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Icon(
                                                  Icons.keyboard_arrow_down,
                                                  size: 20,
                                                  color:
                                                      context.appColors.brand,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (!isMeeting) ...[
                                      _ContactDetailsInfoRow(
                                        label: 'Adres e-mail',
                                        icon: Icons.alternate_email,
                                        contentMinHeight: 40,
                                        value: contact.email,
                                        child: _inlineContactField(
                                          'email',
                                          'Adres e-mail',
                                          contact.email,
                                          'Adres e-mail',
                                          keyboardType:
                                              TextInputType.emailAddress,
                                        ),
                                      ),
                                      _ContactDetailsInfoRow(
                                        label: 'Notatka głosowa',
                                        icon: Icons.graphic_eq,
                                        contentMinHeight: 40,
                                        value: '',
                                        child: DashboardVoiceNotes(
                                          key: ValueKey(
                                            'contact-voice-${contact.id}',
                                          ),
                                          contactId: contact.id,
                                          contactDetail: true,
                                        ),
                                      ),
                                      _ContactDetailsInfoRow(
                                        label: 'Właściciel domu?',
                                        icon: Icons.home_outlined,
                                        contentMinHeight: 40,
                                        value: _isHomeowner ? 'Tak' : 'Nie',
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Właściciel domu?',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: context
                                                      .appColors
                                                      .textPrimary,
                                                ),
                                              ),
                                            ),
                                            SizedBox(
                                              width: 36,
                                              height: 32,
                                              child: Checkbox(
                                                value: _isHomeowner,
                                                visualDensity:
                                                    VisualDensity.compact,
                                                materialTapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                                onChanged: _isSaving
                                                    ? null
                                                    : (checked) {
                                                        if (checked != null) {
                                                          unawaited(
                                                            _setHomeowner(
                                                              checked,
                                                            ),
                                                          );
                                                        }
                                                      },
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      _ContactDetailsInfoRow(
                                        label: 'Ważny kontakt',
                                        icon: Icons.star_outline,
                                        contentMinHeight: 40,
                                        value: contact.isImportant
                                            ? 'Tak'
                                            : 'Nie',
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Ważny kontakt',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: context
                                                      .appColors
                                                      .textPrimary,
                                                ),
                                              ),
                                            ),
                                            SizedBox(
                                              width: 36,
                                              height: 32,
                                              child: Checkbox(
                                                value: contact.isImportant,
                                                visualDensity:
                                                    VisualDensity.compact,
                                                materialTapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                                onChanged: _isSaving
                                                    ? null
                                                    : (_) =>
                                                          _toggleImportantContact(),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: _ContactDetailPicker(
                                              label: 'Posiadany produkt',
                                              value: _ownedProductsSummary(),
                                              showArrow: true,
                                              leading: Image.asset(
                                                'assets/images/owned_box.png',
                                                width: 20,
                                                height: 20,
                                                fit: BoxFit.contain,
                                                semanticLabel:
                                                    'Posiadany produkt',
                                              ),
                                              onTap: _isSaving
                                                  ? null
                                                  : _pickOwnedProduct,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: _ContactDetailPicker(
                                              label: 'Kierunek rozmowy',
                                              showArrow: true,
                                              value: Text(
                                                _interestProductsLabel(),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      _interestProductValues
                                                          .isEmpty
                                                      ? context
                                                            .appColors
                                                            .textSecondary
                                                      : context
                                                            .appColors
                                                            .textPrimary,
                                                  decoration:
                                                      _interestProductValues
                                                          .isEmpty
                                                      ? TextDecoration.underline
                                                      : TextDecoration.none,
                                                  decorationColor: context
                                                      .appColors
                                                      .textSecondary,
                                                ),
                                              ),
                                              onTap: _isSaving || _isAutosaving
                                                  ? null
                                                  : () => setState(
                                                      () => _interestDirectionExpanded =
                                                          !_interestDirectionExpanded,
                                                    ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (_interestDirectionExpanded)
                                        Row(
                                          children: [
                                            const Expanded(
                                              child: SizedBox.shrink(),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: _ConversationDirectionDropdown(
                                                selectedValue:
                                                    _interestProductValues
                                                        .firstOrNull,
                                                onSelected: (value) {
                                                  setState(
                                                    () =>
                                                        _interestDirectionExpanded =
                                                            false,
                                                  );
                                                  unawaited(
                                                    _saveInterestDirection(
                                                      value,
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                    ] else if (_isEditingDetails) ...[
                                      TextField(
                                        controller: _nameController,
                                        decoration: const InputDecoration(
                                          hintText: 'Imię i nazwisko',
                                        ),
                                        onChanged: (_) {
                                          setState(() {});
                                          _queueContactDetailsAutosave();
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      TextField(
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        decoration: const InputDecoration(
                                          hintText: 'Nr telefonu',
                                        ),
                                        onChanged: (_) {
                                          setState(() {});
                                          _queueContactDetailsAutosave();
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      TextField(
                                        controller: _addressController,
                                        decoration: const InputDecoration(
                                          hintText: 'Adres',
                                        ),
                                        onChanged: (_) {
                                          setState(() {});
                                          _queueContactDetailsAutosave();
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      TextField(
                                        controller: _noteController,
                                        minLines: 3,
                                        maxLines: 6,
                                        decoration: InputDecoration(
                                          hintText: isMeeting
                                              ? 'Opis spotkania'
                                              : 'Opis kontaktu',
                                        ),
                                        onChanged: (_) =>
                                            _queueContactDetailsAutosave(),
                                      ),
                                      if (isMeeting) ...[
                                        const SizedBox(height: 12),
                                        _MeetingFields(
                                          date: _contactDate,
                                          time: _contactTime,
                                          onPickDate: _pickContactDate,
                                          onPickTime: _pickContactTime,
                                        ),
                                      ],
                                    ] else ...[
                                      _ContactDetailsInfoRow(
                                        label: 'Imię i nazwisko',
                                        value: _nameController.text,
                                      ),
                                      _ContactDetailsInfoRow(
                                        label: 'Nr telefonu',
                                        value: _phoneController.text,
                                      ),
                                      _ContactDetailsInfoRow(
                                        label: 'Adres',
                                        value: _formatAddressLabel(
                                          address: _addressController.text,
                                          mapAddress: widget.contact.mapAddress,
                                        ),
                                      ),
                                      if (isMeeting) ...[
                                        _ContactDetailsInfoRow(
                                          label: 'Opis spotkania',
                                          value: _noteController.text,
                                        ),
                                        _ContactDetailsInfoRow(
                                          label: 'Data spotkania',
                                          value: _displayDateTime(
                                            _contactDate,
                                            _timeOnly(_contactTime),
                                          ),
                                        ),
                                      ] else ...[
                                        _ContactDetailsInfoRow(
                                          label: 'Opis kontaktu',
                                          value: _noteController.text,
                                        ),
                                        _ContactDetailsInfoRow(
                                          label: 'Posiadany produkt',
                                          value: _contactTypeDetailsLabel(),
                                        ),
                                      ],
                                    ],
                                    if (widget.allowMeetingActions &&
                                        isMeeting) ...[
                                      const SizedBox(height: 12),
                                      _MeetingActionPanel(
                                        onSold: _finishSignedContract,
                                        onNotSold: _finishNotSold,
                                        onPostpone: _postponeMeeting,
                                        onMissed: _finishMissedMeeting,
                                      ),
                                    ],
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                        const SizedBox(height: 8),
                        if (false &&
                            _compactQualityLayoutEnabled &&
                            _isQualityExpanded)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Jakość',
                                      style: TextStyle(
                                        color: context.appColors.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    _ContactQualityStars(
                                      value: _contactQualityStars,
                                      onChanged: _isEditingDetails
                                          ? _changeContactQualityStars
                                          : null,
                                      size: appIconSize,
                                      showEmptyStars: true,
                                    ),
                                  ],
                                ),
                              ),
                              if (!isMeeting)
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      CheckboxListTile(
                                        value: _scheduleMeetingFromContact,
                                        onChanged: _isEditingDetails
                                            ? (value) =>
                                                  _changeScheduleMeetingFromContact(
                                                    value ?? false,
                                                  )
                                            : null,
                                        dense: true,
                                        visualDensity: const VisualDensity(
                                          vertical: -4,
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        title: const Text('Umów spotkanie'),
                                      ),
                                      if (_scheduleMeetingFromContact)
                                        _MeetingFields(
                                          date: _contactDate,
                                          time: _contactTime,
                                          onPickDate: _isEditingDetails
                                              ? _pickContactDate
                                              : null,
                                          onPickTime: _isEditingDetails
                                              ? _pickContactTime
                                              : null,
                                        ),
                                      if (_isWaitingContact)
                                        OutlinedButton.icon(
                                          onPressed: _isEditingDetails
                                              ? _pickFollowUpDateForContact
                                              : null,
                                          icon: const Icon(
                                            Icons.event_outlined,
                                          ),
                                          label: Text(
                                            _contactFollowUpDate == null
                                                ? 'Wybierz dzień'
                                                : _formatDetailsDate(
                                                    _contactFollowUpDate,
                                                  ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeInOut,
                          alignment: Alignment.topCenter,
                          clipBehavior: Clip.hardEdge,
                          child: _isQualityExpanded
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (false &&
                                        _legacyQualityLayoutEnabled &&
                                        _statsCountingLocked)
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Jakość',
                                            style: TextStyle(
                                              color: context
                                                  .appColors
                                                  .textSecondary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          _ContactQualityStars(
                                            value: _contactQualityStars,
                                            onChanged: _isEditingDetails
                                                ? _changeContactQualityStars
                                                : null,
                                            size: appIconSize,
                                            showEmptyStars: true,
                                          ),
                                        ],
                                      )
                                    else if (false &&
                                        _legacyQualityLayoutEnabled &&
                                        _isQualityExpanded)
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Jakość',
                                                style: TextStyle(
                                                  color: context
                                                      .appColors
                                                      .textSecondary,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              _ContactQualityStars(
                                                value: _contactQualityStars,
                                                onChanged: _isEditingDetails
                                                    ? _changeContactQualityStars
                                                    : null,
                                                size: appIconSize,
                                                showEmptyStars: true,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    if (_compactQualityLayoutEnabled &&
                                        _isQualityExpanded &&
                                        !isMeeting) ...[
                                      CheckboxListTile(
                                        value: _scheduleMeetingFromContact,
                                        onChanged: _isEditingDetails
                                            ? (value) =>
                                                  _changeScheduleMeetingFromContact(
                                                    value ?? false,
                                                  )
                                            : null,
                                        dense: true,
                                        visualDensity: const VisualDensity(
                                          vertical: -4,
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        title: Text(
                                          'Umów spotkanie',
                                          style: TextStyle(
                                            color:
                                                context.appColors.textPrimary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (_scheduleMeetingFromContact) ...[
                                        const SizedBox(height: 8),
                                        _MeetingFields(
                                          date: _contactDate,
                                          time: _contactTime,
                                          onPickDate: _isEditingDetails
                                              ? _pickContactDate
                                              : null,
                                          onPickTime: _isEditingDetails
                                              ? _pickContactTime
                                              : null,
                                        ),
                                      ],
                                      CheckboxListTile(
                                        value: _isWaitingContact,
                                        onChanged: _isEditingDetails
                                            ? (value) {
                                                if (value == true) {
                                                  unawaited(
                                                    _toggleScheduledContact(),
                                                  );
                                                }
                                              }
                                            : null,
                                        dense: true,
                                        visualDensity: const VisualDensity(
                                          vertical: -4,
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        title: Text(
                                          'Zaplanuj kontakt',
                                          style: TextStyle(
                                            color:
                                                context.appColors.textPrimary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (_isWaitingContact) ...[
                                        const SizedBox(height: 8),
                                        OutlinedButton.icon(
                                          onPressed: _isEditingDetails
                                              ? _pickFollowUpDateForContact
                                              : null,
                                          icon: const Icon(
                                            Icons.event_outlined,
                                          ),
                                          label: Text(
                                            _contactFollowUpDate == null
                                                ? 'Wybierz dzień'
                                                : _formatDetailsDate(
                                                    _contactFollowUpDate,
                                                  ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                        if (!isMeeting) ...[
                          const SizedBox(height: 10),
                          _ContactDetailsToggle(
                            title: 'Załączniki',
                            expanded: _isAttachmentsExpanded,
                            onTap: () => setState(() {
                              _isAttachmentsExpanded = !_isAttachmentsExpanded;
                            }),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            alignment: Alignment.topCenter,
                            child: _isAttachmentsExpanded
                                ? _buildContactAttachments()
                                : const SizedBox.shrink(),
                          ),
                          const SizedBox(height: 10),
                          _ContactDetailsToggle(
                            title: 'Zadania',
                            expanded: _isTasksExpanded,
                            onTap: () => setState(() {
                              _isTasksExpanded = !_isTasksExpanded;
                            }),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            alignment: Alignment.topCenter,
                            child: _isTasksExpanded
                                ? _buildContactTasks()
                                : const SizedBox.shrink(),
                          ),
                        ],
                        if (_isAutosaving) ...[
                          const SizedBox(height: 10),
                          const LinearProgressIndicator(minHeight: 2),
                        ],
                        if (!isMeeting) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  key: const ValueKey(
                                    'contact-reminder-button',
                                  ),
                                  onPressed: _isSaving || _isAutosaving
                                      ? null
                                      : _isWaitingContact
                                      ? _pickFollowUpDateForContact
                                      : _toggleScheduledContact,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _isWaitingContact
                                        ? Colors.black
                                        : context.appColors.textPrimary,
                                    backgroundColor: Colors.transparent,
                                    side: BorderSide(
                                      color: _isWaitingContact
                                          ? context.appColors.warning
                                          : context.appColors.border,
                                      width: 1,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    shape: const StadiumBorder(),
                                  ),
                                  icon: const Icon(Icons.notifications_none),
                                  label: Text(
                                    _isWaitingContact &&
                                            _contactFollowUpDate != null
                                        ? 'Przypomnienie · ${_formatDetailsDate(_contactFollowUpDate)}'
                                        : 'Dodaj przypomnienie',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: _isWaitingContact
                                          ? Colors.black
                                          : context.appColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              if (_isWaitingContact) ...[
                                const SizedBox(width: 6),
                                IconButton(
                                  tooltip: 'Usuń przypomnienie',
                                  onPressed: _isSaving || _isAutosaving
                                      ? null
                                      : _toggleScheduledContact,
                                  icon: const Icon(Icons.close),
                                  color: context.appColors.textSecondary,
                                ),
                              ],
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        _ContactDetailsToggle(
                          title: 'Historia zdarzeń kontaktu',
                          expanded: _isContactHistoryExpanded,
                          onTap: () {
                            setState(() {
                              _isContactHistoryExpanded =
                                  !_isContactHistoryExpanded;
                            });
                          },
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeInOut,
                          alignment: Alignment.topCenter,
                          clipBehavior: Clip.hardEdge,
                          child: _isContactHistoryExpanded
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(height: 6),
                                    _ContactEventsTimeline(
                                      contact: contact,
                                      contactId: contact.id,
                                      contactName: contact.contactName,
                                      contactAddress: contact.address,
                                      revision: contact,
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!isMeeting && _hasMultiStageLabel(contact))
                Positioned(
                  top: 0,
                  right: 70,
                  child: _ContactLabelRibbon(
                    label: 'Klient kilkuetapowy',
                    onRemove: _isSaving
                        ? null
                        : () => unawaited(_setMultiStageLabel(false)),
                  ),
                ),
              if (showBottomAction)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: bottom + MediaQuery.paddingOf(context).bottom + 12,
                  child: LayoutBuilder(
                    key: const ValueKey('contact-floating-actions'),
                    builder: (context, constraints) {
                      final buttonWidth = constraints.maxWidth * 0.4;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          SizedBox(
                            width: buttonWidth,
                            height: 44,
                            child: _FollowUpActionButton(
                              label: hasScheduledMeeting
                                  ? 'Szczegóły spotkania'
                                  : 'Umów spotkanie',
                              filled: true,
                              fillColor: context.appColors.warning,
                              foregroundColor: Colors.white,
                              selected: _scheduleMeetingFromContact,
                              onPressed: _isSaving
                                  ? null
                                  : hasScheduledMeeting
                                  ? _showMeetingDetails
                                  : _toggleScheduleMeetingFromContact,
                            ),
                          ),
                          SizedBox(
                            width: buttonWidth,
                            height: 44,
                            child: _FollowUpActionButton(
                              label: 'Zadzwoń',
                              icon: Icons.phone_outlined,
                              filled: true,
                              fillColor: context.appColors.brandFill,
                              selected: false,
                              onPressed:
                                  _isSaving ||
                                      _phoneController.text.trim().isEmpty
                                  ? null
                                  : () => _callPhone(
                                      context,
                                      _phoneController.text.trim(),
                                    ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactTasks() {
    final tasks = _contactTasks;
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < tasks.length; index++) ...[
            if (index > 0) Divider(height: 1, color: colors.border),
            Row(
              children: [
                Checkbox(
                  value: tasks[index]['done'] == true,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: _isSavingTasks
                      ? null
                      : (value) =>
                            _setContactTaskDone(tasks[index], value ?? false),
                ),
                Expanded(
                  child: Text(
                    tasks[index]['title']?.toString() ?? '',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 13,
                      decoration: tasks[index]['done'] == true
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edytuj zadanie',
                  visualDensity: VisualDensity.compact,
                  onPressed: _isSavingTasks
                      ? null
                      : () => _editContactTask(tasks[index]),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                ),
                IconButton(
                  tooltip: 'Usuń zadanie',
                  visualDensity: VisualDensity.compact,
                  onPressed: _isSavingTasks
                      ? null
                      : () => _deleteContactTask(tasks[index]),
                  icon: const Icon(Icons.delete_outline, size: 18),
                ),
              ],
            ),
          ],
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'Brak zadań',
                style: TextStyle(color: colors.textSecondary, fontSize: 12),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _taskController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addContactTask(),
                  decoration: const InputDecoration(
                    hintText: 'Nowe zadanie',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Dodaj zadanie',
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: colors.textPrimary,
                      padding: EdgeInsets.zero,
                      side: BorderSide(color: colors.borderStrong),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(appRadius),
                      ),
                    ),
                    onPressed: _isSavingTasks ? null : _addContactTask,
                    child: const Icon(Icons.add),
                  ),
                ),
              ),
            ],
          ),
          if (_isSavingTasks) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(minHeight: 2),
          ],
          const SizedBox(height: 8),
          Divider(height: 1, color: colors.border),
        ],
      ),
    );
  }

  Widget _buildContactAttachments() {
    final attachments = _contactAttachments;
    final photo = attachments['photo'] is Map
        ? Map<String, dynamic>.from(attachments['photo'] as Map)
        : null;
    final pdf = attachments['pdf'] is Map
        ? Map<String, dynamic>.from(attachments['pdf'] as Map)
        : null;
    final border = context.appColors.border;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: photo != null
                    ? Row(
                        children: [
                          InkWell(
                            onTap: () =>
                                _showContactPhoto(photo['path'].toString()),
                            child: SizedBox(
                              width: 56,
                              height: 56,
                              child: FutureBuilder<Uint8List>(
                                future: _supabase.storage
                                    .from('contact-attachments')
                                    .download(photo['path'].toString()),
                                builder: (context, snapshot) => snapshot.hasData
                                    ? Image.memory(
                                        snapshot.data!,
                                        fit: BoxFit.cover,
                                      )
                                    : const Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              photo['name']?.toString() ?? 'Zdjęcie',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 40),
                            enabled: !_isHandlingAttachment,
                            onSelected: (value) {
                              if (value == 'replace') {
                                unawaited(_pickContactAttachment(photo: true));
                              }
                              if (value == 'remove') {
                                unawaited(_removeContactAttachment('photo'));
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'replace',
                                child: Text('Zmień zdjęcie'),
                              ),
                              PopupMenuItem(
                                value: 'remove',
                                child: Text('Usuń zdjęcie'),
                              ),
                            ],
                          ),
                        ],
                      )
                    : OutlinedButton.icon(
                        onPressed: _isHandlingAttachment
                            ? null
                            : () => _pickContactAttachment(photo: true),
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: const Text('Dodaj zdjęcie'),
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: pdf != null
                    ? Row(
                        children: [
                          Icon(
                            Icons.picture_as_pdf_outlined,
                            color: context.appColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: InkWell(
                              onTap: () => _shareContactPdf(
                                pdf['path'].toString(),
                                pdf['name']?.toString() ?? 'dokument.pdf',
                              ),
                              child: Text(
                                pdf['name']?.toString() ?? 'Dokument PDF',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 40),
                            enabled: !_isHandlingAttachment,
                            onSelected: (value) {
                              if (value == 'replace') {
                                unawaited(_pickContactAttachment(photo: false));
                              }
                              if (value == 'remove') {
                                unawaited(_removeContactAttachment('pdf'));
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'replace',
                                child: Text('Zmień plik'),
                              ),
                              PopupMenuItem(
                                value: 'remove',
                                child: Text('Usuń plik'),
                              ),
                            ],
                          ),
                        ],
                      )
                    : OutlinedButton.icon(
                        onPressed: _isHandlingAttachment
                            ? null
                            : () => _pickContactAttachment(photo: false),
                        icon: const Icon(Icons.upload_file_outlined),
                        label: const Text('Dodaj PDF'),
                      ),
              ),
            ],
          ),
          if (_isHandlingAttachment) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(minHeight: 2),
          ],
          const SizedBox(height: 8),
          Divider(height: 1, color: border),
        ],
      ),
    );
  }
}

class _ContactEventsTimeline extends StatefulWidget {
  const _ContactEventsTimeline({
    required this.contact,
    required this.contactId,
    required this.contactName,
    required this.contactAddress,
    required this.revision,
  });

  final Contact contact;
  final String contactId;
  final String contactName;
  final String contactAddress;
  final Object revision;

  @override
  State<_ContactEventsTimeline> createState() => _ContactEventsTimelineState();
}

class _ContactEventsTimelineState extends State<_ContactEventsTimeline> {
  late Future<List<ContactEvent>> _eventsFuture;

  void _retry() {
    setState(() => _eventsFuture = _fetchContactEvents(widget.contactId));
  }

  @override
  void initState() {
    super.initState();
    _eventsFuture = _fetchContactEvents(widget.contactId);
  }

  @override
  void didUpdateWidget(covariant _ContactEventsTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contactId != widget.contactId ||
        !identical(oldWidget.revision, widget.revision)) {
      _eventsFuture = _fetchContactEvents(widget.contactId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ContactEvent>>(
      future: _eventsFuture,
      builder: (context, snapshot) {
        final events = (snapshot.data ?? const <ContactEvent>[])
            .where((event) => _contactEventDisplayLabel(event).isNotEmpty)
            .toList();
        final visibleEvents = _deduplicateContactTimelineEvents(
          events,
        ).take(50).toList();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.appColors.surfaceSoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              else if (snapshot.hasError)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nie udało się załadować historii.',
                      style: TextStyle(
                        color: context.appColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Spróbuj ponownie'),
                    ),
                  ],
                )
              else if (visibleEvents.isEmpty)
                Text(
                  'Historia zacznie się zapisywać od kolejnych akcji.',
                  style: TextStyle(
                    color: context.appColors.textSecondary,
                    fontSize: 12,
                  ),
                )
              else
                ContactHistoryList(
                  entries: [
                    for (final event in visibleEvents)
                      _ContactEventRow(
                        onChanged: _retry,
                        event: event,
                        contact: widget.contact,
                        contactName: widget.contactName,
                        contactAddress: widget.contactAddress,
                        isLast: true,
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ContactEventRow extends StatelessWidget {
  final VoidCallback onChanged;
  const _ContactEventRow({
    required this.onChanged,
    required this.event,
    required this.contact,
    required this.contactName,
    required this.contactAddress,
    required this.isLast,
  });

  final ContactEvent event;
  final Contact contact;
  final String contactName;
  final String contactAddress;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final schedule = _contactEventScheduledDate(event);
    final label = _contactEventDisplayLabel(event);
    final createdAt = event.createdAt?.toLocal();
    final opensMeeting =
        event.eventType == 'meeting_scheduled' ||
        event.eventType == 'meeting_rescheduled' ||
        event.eventType == 'meeting_not_sold' ||
        event.eventType == 'meeting_missed' ||
        event.eventType == 'contract_signed';
    final title = schedule.isEmpty
        ? label
        : '${label.replaceFirst(RegExp(r'\.$'), '')} na $schedule';
    return InkWell(
      onTap: opensMeeting ? () => _openMeetingEvent(context) : null,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(top: 5),
              decoration: BoxDecoration(
                color: context.appColors.brandFill,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            createdAt == null
                                ? 'Bez daty'
                                : _shortDate(createdAt),
                            style: TextStyle(
                              color: context.appColors.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (createdAt != null) ...[
                            const SizedBox(width: 4),
                            Text(
                              '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                color: context.appColors.textSecondary,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '-',
                        style: TextStyle(
                          color: context.appColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: context.appColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            decoration: opensMeeting
                                ? TextDecoration.underline
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_contactEventSecondaryNote(
                    event,
                    contactName: contactName,
                    contactAddress: contactAddress,
                  ).isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      _contactEventSecondaryNote(
                        event,
                        contactName: contactName,
                        contactAddress: contactAddress,
                      ),
                      style: TextStyle(
                        color: context.appColors.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openMeetingEvent(BuildContext context) async {
    final date = DateTime.tryParse(
      event.metadata['contact_date']?.toString() ?? '',
    );
    final time = event.metadata['contact_time']?.toString();
    final isCompleted =
        event.eventType == 'meeting_not_sold' ||
        event.eventType == 'meeting_missed' ||
        event.eventType == 'contract_signed';
    final isContract = event.eventType == 'contract_signed';
    final reason = event.metadata['reason']?.toString() ?? '';
    final meetingContact = contact.copyWith(
      note: event.metadata['note']?.toString() ?? contact.note,
      status: isContract
          ? 'signed_contract'
          : isCompleted
          ? 'meeting_done'
          : 'scheduled_meeting',
      contactDate: date ?? contact.contactDate,
      contactTime: time == null || time.length < 5
          ? contact.contactTime
          : time.substring(0, 5),
      meetingResult: isContract
          ? 'signed_contract'
          : isCompleted
          ? 'not_interested'
          : contact.meetingResult,
      notInterestedReason: reason.isNotEmpty
          ? reason
          : contact.notInterestedReason,
    );
    final updated = await showMeetingDetailsSheet(
      context,
      meetingContact,
      historyEvent: event,
    );
    if (context.mounted && updated != null) onChanged();
  }
}

String _contactEventSecondaryNote(
  ContactEvent event, {
  String? contactName,
  String? contactAddress,
}) {
  final label = _contactEventDisplayLabel(event);
  final metadataNote = event.metadata['note']?.toString().trim();
  if (metadataNote != null && metadataNote.isNotEmpty) {
    return 'Notatka: $metadataNote';
  }
  if (event.eventType == 'meeting_missed') {
    final reason = event.metadata['reason']?.toString().trim();
    if (reason != null && reason.isNotEmpty) return 'Powód: $reason';
    final isJoanna =
        (contactName ?? '').trim().toLowerCase() == 'joanna' &&
        (contactAddress ?? '').trim().toLowerCase() == 'wielowieś 68';
    return 'Powód: ${isJoanna ? 'musiała pozałatwiać sprawy' : 'Brak'}';
  }
  if (event.eventType == 'meeting_not_sold') {
    if (event.eventNote.isNotEmpty && event.eventNote != label) {
      return event.eventNote;
    }
  }
  if (event.eventType == 'contact_archived') {
    final reason = event.metadata['reason']?.toString().trim();
    if (reason != null && reason.isNotEmpty) return 'Powód: $reason';
  }
  return '';
}

String _contactEventScheduledDate(ContactEvent event) {
  if (event.eventType == 'contact_follow_up_scheduled') {
    final date = DateTime.tryParse(
      event.metadata['follow_up_date']?.toString() ?? '',
    );
    if (date == null) return '';
    final allDay =
        event.metadata['follow_up_all_day'] == true ||
        event.metadata['follow_up_all_day']?.toString() == 'true';
    final day = '${_shortDate(date)} ${_weekdayName(date)}';
    return allDay ? day : '$day ${_timeOnly(TimeOfDay.fromDateTime(date))}';
  }
  if (event.eventType != 'meeting_scheduled' &&
      event.eventType != 'meeting_rescheduled') {
    return '';
  }
  final date = DateTime.tryParse(
    event.metadata['contact_date']?.toString() ?? '',
  );
  final time = event.metadata['contact_time']?.toString();
  if (date == null || time == null || time.length < 5) return '';
  return '${_shortDate(date.toLocal())} ${time.substring(0, 5)}';
}

String _contactEventDisplayLabel(ContactEvent event) {
  if (event.eventNote.startsWith('Ustawiono liczenie') ||
      event.eventNote.startsWith('Zmieniono etykietę kontaktu')) {
    return '';
  }
  // Typ i jakość były wcześniejszymi polami CRM. Nie pokazujemy ich
  // historycznych wpisów po usunięciu tych pól z aktualnej mechaniki.
  if (event.eventType == 'contact_type_changed') return '';
  if (event.eventType == 'contact_waiting_changed') return '';
  if (event.eventNote.startsWith('Zmieniono jakość') ||
      event.eventNote.startsWith('Usunięto jakość')) {
    return '';
  }
  final previousStatus = event.metadata['previous_status']?.toString();
  final nextStatus = event.metadata['next_status']?.toString();
  if (event.eventType == 'contact_updated' &&
      previousStatus != null &&
      nextStatus != null &&
      previousStatus != nextStatus) {
    return 'Zmieniono status: ${_contactStatusLabel(previousStatus)} → ${_contactStatusLabel(nextStatus)}';
  }

  final previousQuality = event.metadata['previous_quality'];
  final nextQuality = event.metadata['next_quality'];
  if (event.eventType == 'contact_updated' &&
      previousQuality != null &&
      nextQuality != null &&
      previousQuality != nextQuality) {
    return '';
  }
  if (event.eventType == 'contact_updated') return '';

  if (event.eventType == 'meeting_scheduled') return 'Umówione spotkanie.';
  if (event.eventType == 'meeting_rescheduled') {
    return 'Ponownie umówione spotkanie.';
  }
  if (event.eventType == 'meeting_missed') return 'Spotkanie nieodbyte.';
  if (event.eventType == 'contact_archived') {
    return 'Dodano kontakt do archiwum.';
  }
  if (event.eventType == 'contact_restored_from_contact_archive') {
    return 'Przywrócono kontakt z archiwum.';
  }
  if (event.eventType == 'contact_restored_from_archive') {
    return '';
  }
  if (event.eventType == 'contact_follow_up_scheduled') {
    if (event.eventNote.startsWith('Zaplanowano przyjazd') ||
        event.eventNote.startsWith('Zaplanowano telefon')) {
      return 'Zaplanowano kontakt.';
    }
    return 'Zaplanowano kontakt.';
  }

  return event.eventNote.isEmpty
      ? _contactEventFallbackLabel(event.eventType)
      : event.eventNote;
}

List<ContactEvent> _deduplicateContactTimelineEvents(
  List<ContactEvent> events,
) {
  final visibleEvents = <ContactEvent>[];
  final seenKeys = <String>{};

  for (final event in events) {
    final key = _contactEventDedupeKey(event);
    if (key != null && !seenKeys.add(key)) continue;
    visibleEvents.add(event);
  }

  return visibleEvents;
}

String? _contactEventDedupeKey(ContactEvent event) {
  if (event.eventType != 'contact_follow_up_scheduled') return null;
  final date = event.metadata['follow_up_date']?.toString().trim();
  if (date != null && date.isNotEmpty) {
    final parsed = DateTime.tryParse(date);
    final normalizedDate = parsed == null ? date : _dateOnly(parsed);
    return '${event.eventType}:$normalizedDate';
  }
  final note = event.eventNote
      .replaceFirst('Zaplanowano przyjazd', 'Zaplanowano kontakt')
      .replaceFirst('Zaplanowano telefon', 'Zaplanowano kontakt')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return note.isEmpty ? event.eventType : '${event.eventType}:$note';
}

String _contactStatusLabel(String value) {
  return switch (value) {
    'contact' => 'Kontakt',
    'scheduled_meeting' => 'Umówione spotkanie',
    'meeting_active' => 'Spotkanie trwa',
    'meeting_done' => 'Odbyte spotkanie',
    'signed_contract' => 'Spisana umowa',
    'postponed' => 'Przełożone',
    _ => value,
  };
}

String _contactEventFallbackLabel(String eventType) {
  return switch (eventType) {
    'contact_created' => 'Utworzono kontakt.',
    'contact_updated' => '',
    'contact_type_changed' => 'Zmieniono produkt.',
    'contact_status_changed' => 'Zmieniono historyczny opis kontaktu.',
    'meeting_scheduled' => 'Umówiono spotkanie.',
    'meeting_rescheduled' => 'Przełożono spotkanie.',
    'meeting_not_sold' => 'Spotkanie niesprzedane.',
    'meeting_missed' => 'Spotkanie nieodbyte.',
    'contract_signed' => 'Spisano umowę.',
    'realization_stage_changed' => '',
    'contact_hidden' => 'Kontakt usunięty z aktywnego widoku.',
    _ => 'Zdarzenie kontaktu.',
  };
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _MeetingActionPanel extends StatelessWidget {
  const _MeetingActionPanel({
    required this.onSold,
    required this.onNotSold,
    required this.onPostpone,
    required this.onMissed,
  });

  final VoidCallback onSold;
  final VoidCallback onNotSold;
  final VoidCallback onPostpone;
  final VoidCallback onMissed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MeetingDecisionButton(
            label: 'Spisana umowa',
            icon: Icons.check,
            onTap: onSold,
            filled: true,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MeetingDecisionButton(
            label: 'Brak sprzedaży',
            icon: Icons.close,
            onTap: onNotSold,
          ),
        ),
      ],
    );
  }
}

class _MeetingDecisionButton extends StatelessWidget {
  const _MeetingDecisionButton({
    required this.label,
    this.icon,
    required this.onTap,
    this.filled = false,
    this.alignContentToStart = false,
    this.labelFontSize,
    this.backgroundColor,
    this.foregroundColor,
  });

  final Color? backgroundColor;
  final Color? foregroundColor;
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool filled;
  final bool alignContentToStart;
  final double? labelFontSize;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: alignContentToStart
          ? MainAxisAlignment.start
          : MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: appIconSize),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: labelFontSize == null
                ? null
                : TextStyle(fontSize: labelFontSize),
          ),
        ),
      ],
    );
    return SizedBox(
      height: 46,
      child: filled
          ? FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                side: BorderSide.none,
                backgroundColor: context.appColors.success,
                foregroundColor: foregroundColor ?? Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: alignContentToStart ? 10 : 16,
                ),
              ),
              child: child,
            )
          : FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                side: BorderSide.none,
                backgroundColor:
                    backgroundColor ?? context.appColors.dangerFill,
                foregroundColor: foregroundColor ?? Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: alignContentToStart ? 10 : 16,
                ),
              ),
              child: child,
            ),
    );
  }
}

class _MeetingQuickActionTile extends StatelessWidget {
  const _MeetingQuickActionTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Tooltip(
        message: label,
        child: Material(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              child: Center(
                child: Icon(icon, color: color, size: appIconSize),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
