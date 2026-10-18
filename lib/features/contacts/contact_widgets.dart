part of '../../main.dart';

class _ContactTile extends StatefulWidget {
  const _ContactTile({
    super.key,
    required this.contact,
    required this.isSelected,
    required this.isSelectionMode,
    required this.primaryActionIcon,
    required this.primaryActionLabel,
    required this.onPrimaryAction,
    required this.onDelete,
    required this.onContactChanged,
    required this.onToggleSelection,
    required this.resetSignal,
    this.showContactTypePill = true,
    this.showMeetingHeader = false,
    this.showMeetingActions = false,
    this.primaryActionColor = appBrand,
    this.secondaryActionIcon = Icons.delete_outline,
    this.secondaryActionLabel = 'Usuń',
    this.secondaryActionColor = appDanger,
    this.secondaryConfirmationTitle = 'Czy na pewno chcesz usunąć?',
    this.secondaryConfirmationMessage = '',
  });

  final Contact contact;
  final bool isSelected;
  final bool isSelectionMode;
  final IconData primaryActionIcon;
  final String primaryActionLabel;
  final Future<void> Function() onPrimaryAction;
  final Future<void> Function() onDelete;
  final ValueChanged<Contact> onContactChanged;
  final VoidCallback onToggleSelection;
  final int resetSignal;
  final bool showContactTypePill;
  final bool showMeetingHeader;
  final bool showMeetingActions;
  final Color primaryActionColor;
  final IconData secondaryActionIcon;
  final String secondaryActionLabel;
  final Color secondaryActionColor;
  final String secondaryConfirmationTitle;
  final String secondaryConfirmationMessage;

  @override
  State<_ContactTile> createState() => _ContactTileState();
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
        color: appSurfaceSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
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
                  color: columns == value ? appBrandSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  value.toString(),
                  style: TextStyle(
                    color: columns == value ? appBrand : appTextSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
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
        color: appSurfaceSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Zebrane kontakty',
            style: TextStyle(
              color: appTextSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            count.toString(),
            style: const TextStyle(
              color: appTextPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w900,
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
          color: appSurfaceSoft,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 34,
            constraints: const BoxConstraints(minWidth: 0),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: appBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: safeMode,
                isDense: true,
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  size: 18,
                  color: appTextSecondary,
                ),
                dropdownColor: appSurfaceSoft,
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
                    value: 'quality',
                    child: _ContactSortDropdownLabel(
                      icon: Icons.star_rounded,
                      label: 'Jakość',
                    ),
                  ),
                  const DropdownMenuItem<String>(
                    value: 'important',
                    child: _ContactSortDropdownLabel(
                      icon: Icons.priority_high_rounded,
                      label: 'Ważne',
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
        Icon(icon, size: 16, color: appTextSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: appTextSecondary,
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
  const _ContactDetailsInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: appTextSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value.trim().isEmpty ? 'Brak' : value.trim(),
            style: const TextStyle(
              color: appTextPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTileState extends State<_ContactTile> {
  late Contact _displayContact;
  bool _leftActionsOpen = false;
  bool _rightActionsOpen = false;
  double _dragOffset = 0;

  @override
  void initState() {
    super.initState();
    _displayContact = widget.contact;
  }

  @override
  void didUpdateWidget(covariant _ContactTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contact != widget.contact) {
      _displayContact = widget.contact;
    }
    if (oldWidget.resetSignal != widget.resetSignal) {
      setState(() {
        _leftActionsOpen = false;
        _rightActionsOpen = false;
        _dragOffset = 0;
      });
    }
    if (oldWidget.showMeetingActions && !widget.showMeetingActions) {
      setState(() {
        _leftActionsOpen = false;
        _rightActionsOpen = false;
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
    final updatedContact = await showContactDetailsSheet(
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
    final status = _statusByValue(contact.status);
    final contactTypeStatuses = _contactTypeStatusesFor(contact);
    final subtitle = _contactSubtitle(contact);
    final isMeetingTile =
        widget.showMeetingHeader &&
        _stageForContactStatus(contact.status) == 'meeting';
    final showContactHeader = !isMeetingTile && widget.showContactTypePill;
    final intuition = contact.agentIntuition ?? 'unknown';
    final isWaitingContact = contact.contactNotification != null;
    final swipeEnabled = !widget.isSelectionMode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompactCard = constraints.maxWidth < 220;
          final actionThreshold = constraints.maxWidth * 0.3;
          final deleteActionWidth = actionThreshold;
          final primaryActionWidth = widget.showMeetingActions
              ? actionThreshold
              : 0.0;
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
                _rightActionsOpen = false;
              });
            },
            onHorizontalDragEnd: (details) async {
              if (!swipeEnabled) return;
              if (widget.showMeetingActions && _dragOffset >= actionThreshold) {
                setState(() {
                  _dragOffset = primaryActionWidth;
                  _leftActionsOpen = true;
                  _rightActionsOpen = false;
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
                  _rightActionsOpen = false;
                });
                await _confirmDelete(context);
              } else {
                setState(() {
                  _dragOffset = 0;
                  _leftActionsOpen = false;
                  _rightActionsOpen = false;
                });
              }
            },
            onHorizontalDragCancel: () {
              if (!swipeEnabled) return;
              setState(() {
                _dragOffset = _leftActionsOpen ? primaryActionWidth : 0;
                _rightActionsOpen = false;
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
                if (swipeEnabled)
                  Positioned.fill(
                    right: 0,
                    child: _SwipeDeleteActionPane(
                      onPressed: () => _confirmDelete(context),
                    ),
                  ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOutCubic,
                  transform: Matrix4.translationValues(_dragOffset, 0, 0),
                  child: Material(
                    color: widget.isSelected ? appBrandSoft : appSurfaceSoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: widget.isSelected ? appBrand : appBorderStrong,
                        width: widget.isSelected ? 2 : 1,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: widget.isSelectionMode
                          ? widget.onToggleSelection
                          : (_leftActionsOpen || _rightActionsOpen)
                          ? () => setState(() {
                              _leftActionsOpen = false;
                              _rightActionsOpen = false;
                              _dragOffset = 0;
                            })
                          : () => _openContactDetails(context, contact),
                      onLongPress: widget.onToggleSelection,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isMeetingTile || showContactHeader) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: isMeetingTile
                                        ? Text(
                                            _meetingDateTimeText(contact),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: appTextPrimary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          )
                                        : InkWell(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            onTap: () =>
                                                _pickAndSaveContactTypes(
                                                  context,
                                                  contact,
                                                ),
                                            child: _ContactTypeDots(
                                              statuses: contactTypeStatuses,
                                              onAddTap: () =>
                                                  _pickAndSaveContactTypes(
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
                                      style: const TextStyle(
                                        color: appTextSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                  if (!isMeetingTile && isWaitingContact) ...[
                                    const SizedBox(width: 8),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(999),
                                      onTap: () =>
                                          _toggleWaitingContactFromTile(
                                            contact,
                                          ),
                                      child: const Padding(
                                        padding: EdgeInsets.all(2),
                                        child: Icon(
                                          Icons.schedule_outlined,
                                          size: 19,
                                          color: appTextPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Divider(
                                height: 1,
                                thickness: 1,
                                color: appBorder,
                              ),
                              const SizedBox(height: 4),
                            ],
                            Row(
                              children: [
                                if (widget.isSelectionMode) ...[
                                  Icon(
                                    widget.isSelected
                                        ? Icons.check_circle
                                        : Icons.radio_button_unchecked,
                                    color: appBrand,
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                if (!isMeetingTile) ...[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 4,
                                    ),
                                    child: CircleAvatar(
                                      backgroundColor: status.color.withValues(
                                        alpha: 0.14,
                                      ),
                                      foregroundColor: status.color,
                                      child: Text(
                                        _initials(contact.contactName),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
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
                                          style: const TextStyle(
                                            color: appTextPrimary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (contact.isImportant) ...[
                                        const SizedBox(width: 5),
                                        const Icon(
                                          Icons.priority_high_rounded,
                                          size: 16,
                                          color: appDanger,
                                        ),
                                      ],
                                      if (!isMeetingTile &&
                                          intuition != 'unknown') ...[
                                        const SizedBox(width: 8),
                                        _AgentIntuitionLabel(value: intuition),
                                      ],
                                    ],
                                  ),
                                ),
                                if (!widget.isSelectionMode) ...[
                                  const SizedBox(width: 10),
                                  if (isMeetingTile)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Nawiguj',
                                          visualDensity: VisualDensity.compact,
                                          onPressed: contact.address.isEmpty
                                              ? null
                                              : () => _openMap(
                                                  context,
                                                  contact.address,
                                                ),
                                          icon: const Icon(Icons.home_outlined),
                                        ),
                                        IconButton(
                                          tooltip: 'Zadzwoń',
                                          visualDensity: VisualDensity.compact,
                                          onPressed: contact.phone.isEmpty
                                              ? null
                                              : () => _callPhone(
                                                  context,
                                                  contact.phone,
                                                ),
                                          icon: const Icon(
                                            Icons.phone_outlined,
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
                                        _displayTileContactAddress(
                                              contact,
                                            ).isEmpty
                                            ? 'Brak adresu'
                                            : _displayTileContactAddress(
                                                contact,
                                              ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          color: appTextSecondary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          height: 1.12,
                                        ),
                                      ),
                                    ),
                                ],
                              ],
                            ),
                            if (isCompactCard &&
                                !isMeetingTile &&
                                !widget.isSelectionMode) ...[
                              const SizedBox(height: 4),
                              Text(
                                _displayTileContactAddress(contact).isEmpty
                                    ? 'Brak adresu'
                                    : _displayTileContactAddress(contact),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: appTextSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  height: 1.12,
                                ),
                              ),
                            ],
                            if (subtitle.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              const Divider(
                                height: 1,
                                thickness: 1,
                                color: appBorder,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: appTextSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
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
      await widget.onDelete();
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
      await widget.onPrimaryAction();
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
              icon: const Icon(Icons.close, size: 20),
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
    this.size = 18,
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
                    : appTextPrimary,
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
          style: const TextStyle(
            color: appTextSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Container(height: 1, color: appTextSecondary)),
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
            style: const TextStyle(
              color: appTextSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Container(height: 1, color: appTextSecondary)),
          Icon(
            expanded
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded,
            color: appTextSecondary,
            size: 20,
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
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? appBrand : Colors.transparent,
        foregroundColor: selected ? Colors.white : appTextPrimary,
        disabledForegroundColor: appTextPrimary,
        side: const BorderSide(color: appBrand),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        minimumSize: const Size(0, 42),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: selected ? Colors.white : appTextPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _AgentIntuitionLabel extends StatelessWidget {
  const _AgentIntuitionLabel({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    if (!_hasContactLabel(value)) return const SizedBox.shrink();
    final label = _contactLabelStatus(value);
    return Icon(
      label.icon ?? Icons.sell_outlined,
      size: 16,
      color: label.color,
    );
  }
}

class _ContactLabelIconButton extends StatelessWidget {
  const _ContactLabelIconButton({
    required this.currentValue,
    required this.onSelected,
    required this.enabled,
  });

  final String currentValue;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final hasLabel = _hasContactLabel(currentValue);
    final selectedLabel = _contactLabelStatus(currentValue);

    return PopupMenuButton<String>(
      tooltip: 'Etykieta kontaktu',
      enabled: enabled,
      icon: Icon(
        hasLabel
            ? selectedLabel.icon ?? Icons.sell_outlined
            : Icons.sell_outlined,
        color: hasLabel
            ? selectedLabel.color
            : appTextSecondary.withValues(alpha: 0.48),
      ),
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final label in _contactLabels)
          PopupMenuItem<String>(
            value: label.value,
            child: Row(
              children: [
                Icon(label.icon, color: label.color, size: 20),
                const SizedBox(width: 10),
                Text(label.label),
              ],
            ),
          ),
      ],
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
  VoidCallback? onOpenSettings,
}) {
  return showModalBottomSheet<String?>(
    context: context,
    useSafeArea: true,
    builder: (context) {
      return ValueListenableBuilder<List<ContactStatus>>(
        valueListenable: _customContactStatusesNotifier,
        builder: (context, _, child) {
          final categories = _contactProductCategories;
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
                              fontWeight: FontWeight.w900,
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
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: categories.fold<int>(
                          0,
                          (count, category) =>
                              count + 1 + category.products.length,
                        ),
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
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
                                productIndex < category.products.length) {
                              final type = category.products[productIndex];
                              return _EditableContactTypeListTile(
                                type: type,
                                selected: selectedValue == type.value,
                                onSelect: () {
                                  Navigator.of(context).pop(
                                    selectedValue == type.value
                                        ? null
                                        : type.value,
                                  );
                                },
                              );
                            }
                            cursor += category.products.length;
                          }
                          final type = categories.first.products.first;
                          return _EditableContactTypeListTile(
                            type: type,
                            selected: selectedValue == type.value,
                            onSelect: () {
                              Navigator.of(context).pop(
                                selectedValue == type.value ? null : type.value,
                              );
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
}

class _ContactTypeSelector extends StatelessWidget {
  const _ContactTypeSelector({
    required this.selectedValues,
    required this.onToggle,
    required this.onOpenSettings,
  });

  final List<String> selectedValues;
  final ValueChanged<ContactStatus> onToggle;
  final VoidCallback onOpenSettings;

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
                                    fontWeight: FontWeight.w900,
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
                            const Text(
                              'Dodaj produkty w ustawieniach.',
                              style: TextStyle(color: appTextSecondary),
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

    if (types.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: appSurfaceSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: appBorder),
              ),
              child: const Text(
                'Wybierz produkt.',
                style: TextStyle(color: appTextSecondary, fontSize: 12),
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
  const _ContactProductCategoryHeader({required this.category});

  final ContactProductCategory category;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Row(
        children: [
          Icon(category.icon, size: 18, color: appTextSecondary),
          const SizedBox(width: 8),
          Text(
            category.label,
            style: const TextStyle(
              color: appTextSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditableContactTypeListTile extends StatefulWidget {
  const _EditableContactTypeListTile({
    required this.type,
    required this.selected,
    required this.onSelect,
  });

  final ContactStatus type;
  final bool selected;
  final VoidCallback onSelect;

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
            border: Border.all(
              color: widget.selected ? appTextPrimary : appBorderStrong,
            ),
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
                        style: const TextStyle(fontWeight: FontWeight.w800),
                        onSubmitted: (_) => _save(),
                      )
                    : Text(
                        widget.type.label,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
              IconButton(
                tooltip: _isEditing ? 'Zapisz' : 'Edytuj nazwę',
                visualDensity: VisualDensity.compact,
                onPressed: _isSaving
                    ? null
                    : (_isEditing ? _save : _startEditing),
                icon: Icon(
                  _isEditing ? Icons.check : Icons.edit,
                  size: 20,
                  color: _isEditing ? appTextPrimary : appTextSecondary,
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
            color: appSurfaceSoft,
            shape: label == null ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: label == null ? null : BorderRadius.circular(999),
            border: Border.all(color: appBorderStrong),
          ),
          child: label == null
              ? const Icon(Icons.add, size: 18, color: appTextSecondary)
              : Text(
                  label,
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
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
          color: appSurfaceSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? appTextPrimary : appBorderStrong,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              type.label,
              style: TextStyle(
                color: selected ? appTextPrimary : appTextSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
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
                          fontWeight: FontWeight.w900,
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
              Icon(icon, color: appSurface, size: label.isEmpty ? 36 : 24),
              if (label.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: appSurface,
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
  const _SwipeDeleteActionPane({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: 0.3,
        heightFactor: 1,
        child: Material(
          color: appDanger,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onPressed,
            child: const Center(
              child: Icon(Icons.close, color: Colors.white, size: 30),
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
}) {
  return showModalBottomSheet<Contact>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ContactDetailsSheet(
      contact: contact,
      allowMeetingActions: allowMeetingActions,
    ),
  );
}

class ContactDetailsSheet extends StatefulWidget {
  const ContactDetailsSheet({
    super.key,
    required this.contact,
    this.allowMeetingActions = true,
  });

  final Contact contact;
  final bool allowMeetingActions;

  @override
  State<ContactDetailsSheet> createState() => _ContactDetailsSheetState();
}

class _ContactDetailActionTile extends StatelessWidget {
  const _ContactDetailActionTile({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.muted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(44),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        foregroundColor: muted ? appMuted : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _ContactDetailsSheetState extends State<ContactDetailsSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _noteController;
  late String _status;
  late List<String> _contactTypes;
  late DateTime _contactDate;
  late TimeOfDay _contactTime;
  int _contactQualityStars = 0;
  String _agentIntuition = 'unknown';
  bool _isWaitingContact = false;
  String? _followUpType;
  String? _savedFollowUpType;
  DateTime? _savedFollowUpDate;
  DateTime? _contactFollowUpDate;
  bool _followUpAllDay = false;
  bool _countInStats = true;
  bool _statsCountingLocked = false;
  bool _scheduleMeetingFromContact = false;
  bool _isEditingDetails = false;
  bool _isSaving = false;
  Timer? _autosaveTimer;
  bool _isAutosaving = false;
  bool _isContactHistoryExpanded = true;
  bool _isContactDataExpanded = true;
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
    _agentIntuition = _normalizeContactThinkingStyle(contact.agentIntuition);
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
    unawaited(_loadBusinessCardPath());
    unawaited(_loadStatsCounting());
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _noteController.dispose();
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
      'agent_intuition': _agentIntuition,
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
  }

  Future<void> _toggleImportant() async {
    if (_isSaving) return;

    final currentContact = contact;
    final nextImportant = !currentContact.isImportant;
    setState(() => _isSaving = true);
    try {
      final updatedData = await _supabase
          .from('contacts')
          .update({'is_important': nextImportant})
          .eq('id', currentContact.id)
          .select()
          .single();
      if (!mounted) return;
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_updated',
        eventNote: nextImportant
            ? 'Oznaczono kontakt jako ważny.'
            : 'Usunięto oznaczenie ważnego kontaktu.',
        metadata: {
          'previous_is_important': currentContact.isImportant,
          'next_is_important': updatedContact.isImportant,
        },
      );
      if (!mounted) return;
      setState(() => _latestSavedContact = updatedContact);
      _contactsRefreshNotifier.value++;
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveContactDetailsInline() async {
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
      if (!mounted) return;

      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      final previousQuality = _contactQualityStarsFromRaw(
        currentContact.contactQuality,
      );
      final nextQuality = _contactQualityStarsFromRaw(
        updatedContact.contactQuality,
      );
      final qualityChanged = previousQuality != nextQuality;
      final previousIntuition = currentContact.agentIntuition ?? 'unknown';
      final nextIntuition = updatedContact.agentIntuition ?? 'unknown';
      final intuitionChanged = previousIntuition != nextIntuition;
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_updated',
        eventNote: intuitionChanged
            ? 'Zmieniono etykietę kontaktu na ${_agentIntuitionLabel(nextIntuition)}.'
            : qualityChanged
            ? 'Zmieniono jakość na $nextQuality ${nextQuality == 1 ? 'gwiazdkę' : 'gwiazdki'}. '
            : 'Autozapis zmian w kontakcie.',
        metadata: {
          'previous_status': currentContact.status,
          'next_status': updatedContact.status,
          'previous_quality': previousQuality,
          'next_quality': nextQuality,
          'previous_agent_intuition': previousIntuition,
          'next_agent_intuition': nextIntuition,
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
        _isEditingDetails = false;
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

  Future<void> _returnMeetingToContact() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);
    try {
      final currentContact = contact;
      await _setContactStatsCounting(
        contact: currentContact,
        countInStats: false,
      );
      final updatedData = await _supabase
          .from('contacts')
          .update({
            'status': 'contact',
            'contact_date': null,
            'contact_time': null,
            'meeting_time': null,
          })
          .eq('id', currentContact.id)
          .select()
          .single();
      if (!mounted) return;

      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'meeting_returned_to_contact',
        eventNote: 'Przywrócono spotkanie do kontaktu.',
        metadata: {
          'previous_status': currentContact.status,
          'next_status': updatedContact.status,
          'contact_date': currentContact.contactDate?.toIso8601String(),
          'contact_time': currentContact.contactTime,
        },
      );
      _statsRefreshNotifier.value++;
      _contactsRefreshNotifier.value++;
      if (!mounted) return;
      Navigator.of(context).pop(updatedContact);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Spotkanie przywrócono do kontaktu.')),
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

  void _changeCountInStats(bool value) {
    if (!_isEditingDetails) return;
    setState(() {
      _countInStats = value;
      if (value) _statsCountingLocked = true;
    });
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
        content: const Text(
          'Kontakt można przywrócić z zakładki Ustawienia → Archiwum w ciągu 30 dni od zmiany statusu.',
          style: TextStyle(
            color: appTextSecondary,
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
    await _moveContactToClients();
  }

  Future<void> _moveContactToClients() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    final intake = await _showRealizationIntakeDialog(
      context,
      contactName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      meetingAddress: _addressController.text.trim(),
    );
    if (intake == null) return;

    setState(() => _isSaving = true);
    try {
      await _supabase.from('clients').insert({
        'agent_id': user.id,
        'source_contact_id': contact.id,
        'client_name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'correspondence_address': _addressController.text.trim(),
        'installation_address': intake.installationAddress,
        'product_name': intake.productName,
        'contract_signed_at': _dateOnly(DateTime.now()),
        'execution_method': intake.executionMethod,
        'gross_amount': intake.amount,
        'status': intake.status,
      });

      final updatedData = await _supabase
          .from('contacts')
          .update({
            'status': 'signed_contract',
            'moved_to_client_at': DateTime.now().toIso8601String(),
            'note': _mergeNote(
              'Wynik spotkania: spisana umowa. Przeniesiono do W realizacji.',
            ),
          })
          .eq('id', contact.id)
          .select()
          .single();

      if (!mounted) return;
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contract_signed',
        eventNote: 'Spisano umowę i przeniesiono kontakt do realizacji.',
        metadata: {
          'previous_status': contact.status,
          'contact_date': updatedContact.contactDate?.toIso8601String(),
          'contact_time': updatedContact.contactTime,
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop(updatedContact);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kontakt przeniesiony do W realizacji.')),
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
    if (!_isEditingDetails) return;
    final nextTypes = _contactTypes.contains(type.value)
        ? <String>[]
        : <String>[type.value];

    setState(() => _contactTypes = nextTypes);
  }

  Future<void> _changeContactThinkingStyle(String value) async {
    if (_isSaving) return;
    final normalized = _normalizeContactThinkingStyle(value);
    if (_agentIntuition == normalized) return;
    setState(() => _agentIntuition = normalized);

    final currentContact = contact;
    setState(() => _isSaving = true);
    try {
      final updatedData = await _supabase
          .from('contacts')
          .update({'agent_intuition': normalized})
          .eq('id', currentContact.id)
          .select()
          .single();
      if (!mounted) return;
      final updatedContact = Contact.fromMap(
        Map<String, dynamic>.from(updatedData),
      );
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_updated',
        eventNote:
            'Zmieniono etykietę kontaktu na ${_agentIntuitionLabel(normalized)}.',
        metadata: {
          'previous_agent_intuition':
              currentContact.agentIntuition ?? 'unknown',
          'next_agent_intuition': normalized,
        },
      );
      if (!mounted) return;
      setState(() => _latestSavedContact = updatedContact);
      _contactsRefreshNotifier.value++;
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        _agentIntuition = _normalizeContactThinkingStyle(
          currentContact.agentIntuition,
        );
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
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

  String _contactLabelDetailsLabel() {
    return _hasContactLabel(_agentIntuition)
        ? _contactProcessStageLabel(_agentIntuition)
        : 'Brak';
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

  @override
  Widget build(BuildContext context) {
    final status = _statusByValue(_status);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final isMeeting = _stageForContactStatus(_status) == 'meeting';

    return WillPopScope(
      onWillPop: () async {
        if (_isEditingDetails) {
          await _saveContactDetailsInline();
        }
        return true;
      },
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.84,
        child: Padding(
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: status.color.withValues(alpha: 0.14),
                        foregroundColor: status.color,
                        child: Text(_initials(contact.contactName)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    _nameController.text.trim().isEmpty
                                        ? 'Bez nazwy'
                                        : _nameController.text.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: contact.isImportant
                                ? 'Usuń oznaczenie ważne'
                                : 'Oznacz jako ważne',
                            onPressed: _isSaving
                                ? null
                                : () => unawaited(_toggleImportant()),
                            icon: Icon(
                              Icons.priority_high_rounded,
                              color: contact.isImportant
                                  ? appDanger
                                  : appTextSecondary.withValues(alpha: 0.62),
                            ),
                          ),
                          _ContactLabelIconButton(
                            currentValue: _agentIntuition,
                            enabled: !_isSaving,
                            onSelected: (value) =>
                                unawaited(_changeContactThinkingStyle(value)),
                          ),
                          IconButton(
                            tooltip: _isEditingDetails ? 'Zapisz' : 'Edytuj',
                            onPressed: _isSaving
                                ? null
                                : () {
                                    if (_isEditingDetails) {
                                      unawaited(_saveContactDetailsInline());
                                    } else {
                                      setState(() {
                                        _isEditingDetails = true;
                                        _isContactDataExpanded = true;
                                      });
                                    }
                                  },
                            icon: Icon(
                              _isEditingDetails ? Icons.check : Icons.edit,
                              color: appTextPrimary,
                            ),
                          ),
                          if (isMeeting)
                            PopupMenuButton<String>(
                              tooltip: 'Więcej',
                              icon: const Icon(
                                Icons.more_vert,
                                color: appTextPrimary,
                              ),
                              enabled: !_isSaving,
                              onSelected: (value) {
                                if (value == 'return_to_contact') {
                                  unawaited(_returnMeetingToContact());
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem<String>(
                                  value: 'return_to_contact',
                                  child: Text('Przywróć do kontaktu'),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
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
                          final address = _addressController.text.trim();
                          return Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _ContactDetailActionTile(
                                      icon: Icons.phone,
                                      label: 'Zadzwoń',
                                      onPressed: phone.isEmpty
                                          ? null
                                          : () => _callPhone(context, phone),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _ContactDetailActionTile(
                                      icon: Icons.home,
                                      label: 'Podjedź',
                                      onPressed: address.isEmpty
                                          ? null
                                          : () => _openMap(context, address),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: _ContactDetailActionTile(
                                      icon: Icons.sms_outlined,
                                      label: 'Wyślij SMS',
                                      onPressed: phone.isEmpty
                                          ? null
                                          : () => _sendSms(context, phone),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _ContactDetailActionTile(
                                      icon: Icons.badge_outlined,
                                      label: 'Wizytówka',
                                      onPressed: phone.isEmpty
                                          ? null
                                          : () => _sendBusinessCard(
                                              context,
                                              phone: phone,
                                            ),
                                      muted: !hasBusinessCard,
                                    ),
                                  ),
                                ],
                              ),
                              if (!isMeeting) ...[
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: _FollowUpActionButton(
                                        label: 'Umów spotkanie',
                                        selected: _scheduleMeetingFromContact,
                                        onPressed: () =>
                                            _toggleScheduleMeetingFromContact(),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: _FollowUpActionButton(
                                        label: 'Zaplanuj kontakt',
                                        selected: _isWaitingContact,
                                        onPressed: _toggleScheduledContact,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          );
                        },
                      );
                    },
                  ),
                  if (!isMeeting && _isEditingDetails) ...[
                    const SizedBox(height: 10),
                    const _ContactDetailsSectionTitle('Produkt'),
                    const SizedBox(height: 6),
                    _ContactTypeSelector(
                      selectedValues: _contactTypes,
                      onToggle: _toggleContactType,
                      onOpenSettings: () => _pushSettingsSubpage(
                        context,
                        const ContactStatusesPage(closeToContactDetails: true),
                      ),
                    ),
                  ],
                  if (widget.allowMeetingActions && isMeeting) ...[
                    const SizedBox(height: 12),
                    _MeetingActionPanel(
                      onSold: _finishSignedContract,
                      onNotSold: _finishNotSold,
                      onPostpone: _postponeMeeting,
                      onMissed: _finishMissedMeeting,
                    ),
                  ],
                  const SizedBox(height: 2),
                  _ContactDetailsToggle(
                    title: 'Dane kontaktu',
                    expanded: _isContactDataExpanded,
                    onTap: () => setState(() {
                      _isContactDataExpanded = !_isContactDataExpanded;
                    }),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    alignment: Alignment.topCenter,
                    clipBehavior: Clip.hardEdge,
                    child: _isContactDataExpanded
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 6),
                              if (_isEditingDetails) ...[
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
                                _ContactDetailsInfoRow(
                                  label: 'Etykieta kontaktu',
                                  value: _contactLabelDetailsLabel(),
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
                                    label: 'Produkt',
                                    value: _contactTypeDetailsLabel(),
                                  ),
                                ],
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
                              const Text(
                                'Jakość',
                                style: TextStyle(
                                  color: appTextSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _ContactQualityStars(
                                value: _contactQualityStars,
                                onChanged: _isEditingDetails
                                    ? _changeContactQualityStars
                                    : null,
                                size: 20,
                                showEmptyStars: true,
                              ),
                            ],
                          ),
                        ),
                        if (!isMeeting)
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                    icon: const Icon(Icons.event_outlined),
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
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (false &&
                                  _legacyQualityLayoutEnabled &&
                                  _statsCountingLocked)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Jakość',
                                      style: TextStyle(
                                        color: appTextSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    _ContactQualityStars(
                                      value: _contactQualityStars,
                                      onChanged: _isEditingDetails
                                          ? _changeContactQualityStars
                                          : null,
                                      size: 20,
                                      showEmptyStars: true,
                                    ),
                                  ],
                                )
                              else if (false &&
                                  _legacyQualityLayoutEnabled &&
                                  _isQualityExpanded)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CheckboxListTile(
                                      value: _countInStats,
                                      onChanged: _isEditingDetails
                                          ? (value) => _changeCountInStats(
                                              value ?? true,
                                            )
                                          : null,
                                      dense: true,
                                      visualDensity: const VisualDensity(
                                        vertical: -4,
                                      ),
                                      contentPadding: EdgeInsets.zero,
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                      title: const Text(
                                        'Dolicz do statystyk',
                                        style: TextStyle(
                                          color: appTextPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Jakość',
                                          style: TextStyle(
                                            color: appTextSecondary,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        _ContactQualityStars(
                                          value: _contactQualityStars,
                                          onChanged: _isEditingDetails
                                              ? _changeContactQualityStars
                                              : null,
                                          size: 20,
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
                                  title: const Text(
                                    'Umów spotkanie',
                                    style: TextStyle(
                                      color: appTextPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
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
                                  title: const Text(
                                    'Zaplanuj kontakt',
                                    style: TextStyle(
                                      color: appTextPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (_isWaitingContact) ...[
                                  const SizedBox(height: 8),
                                  OutlinedButton.icon(
                                    onPressed: _isEditingDetails
                                        ? _pickFollowUpDateForContact
                                        : null,
                                    icon: const Icon(Icons.event_outlined),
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
                  if (_isAutosaving) ...[
                    const SizedBox(height: 10),
                    const LinearProgressIndicator(minHeight: 2),
                  ],
                  const SizedBox(height: 10),
                  _ContactDetailsToggle(
                    title: 'Historia zdarzeń kontaktu',
                    expanded: _isContactHistoryExpanded,
                    onTap: () {
                      setState(() {
                        _isContactHistoryExpanded = !_isContactHistoryExpanded;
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
                                contactId: contact.id,
                                contactName: contact.contactName,
                                contactAddress: contact.address,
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
      ),
    );
  }
}

class _ContactEventsTimeline extends StatelessWidget {
  const _ContactEventsTimeline({
    required this.contactId,
    required this.contactName,
    required this.contactAddress,
  });

  final String contactId;
  final String contactName;
  final String contactAddress;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ContactEvent>>(
      future: _fetchContactEvents(contactId),
      builder: (context, snapshot) {
        final events = (snapshot.data ?? const <ContactEvent>[])
            .where((event) => _contactEventDisplayLabel(event).isNotEmpty)
            .toList();
        final visibleEvents = _deduplicateContactTimelineEvents(events);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: appSurfaceSoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: appBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              else if (visibleEvents.isEmpty)
                const Text(
                  'Historia zacznie się zapisywać od kolejnych akcji.',
                  style: TextStyle(color: appTextSecondary, fontSize: 12),
                )
              else
                for (var index = 0; index < visibleEvents.length; index++)
                  _ContactEventRow(
                    event: visibleEvents[index],
                    contactName: contactName,
                    contactAddress: contactAddress,
                    isLast: index == visibleEvents.length - 1,
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _ClientRealizationEventsTimeline extends StatelessWidget {
  const _ClientRealizationEventsTimeline({required this.client});

  final Client client;

  @override
  Widget build(BuildContext context) {
    if (client.sourceContactId.isEmpty) {
      return const _ClientEventsEmptyTimeline();
    }

    return FutureBuilder<List<ContactEvent>>(
      future: _fetchContactEvents(client.sourceContactId),
      builder: (context, snapshot) {
        final events = _deduplicateContactTimelineEvents(
          (snapshot.data ?? const <ContactEvent>[])
              .where((event) => _contactEventDisplayLabel(event).isNotEmpty)
              .toList(),
        );

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: appSurfaceSoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: appBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Historia zdarzeń realizacji',
                style: TextStyle(
                  color: appTextPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              else if (events.isEmpty)
                const Text(
                  'Historia zacznie się zapisywać od kolejnych akcji.',
                  style: TextStyle(color: appTextSecondary, fontSize: 12),
                )
              else
                for (var index = 0; index < events.length; index++)
                  _ContactEventRow(
                    event: events[index],
                    contactName: '',
                    contactAddress: '',
                    isLast: index == events.length - 1,
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _ClientEventsEmptyTimeline extends StatelessWidget {
  const _ClientEventsEmptyTimeline();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: appSurfaceSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: appBorder),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Historia zdarzeń realizacji',
            style: TextStyle(
              color: appTextPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Historia zacznie się zapisywać od kolejnych akcji.',
            style: TextStyle(color: appTextSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ContactEventRow extends StatelessWidget {
  const _ContactEventRow({
    required this.event,
    required this.contactName,
    required this.contactAddress,
    required this.isLast,
  });

  final ContactEvent event;
  final String contactName;
  final String contactAddress;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.only(top: 5),
            decoration: const BoxDecoration(
              color: appBrand,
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
                    Text(
                      _contactEventDateText(event.createdAt),
                      style: const TextStyle(
                        color: appTextSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      '-',
                      style: TextStyle(color: appTextSecondary, fontSize: 11),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _contactEventDisplayLabel(event),
                        style: const TextStyle(
                          color: appTextPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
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
                    style: const TextStyle(
                      color: appTextSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (_contactEventMeetingDateNote(event).isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    _contactEventMeetingDateNote(event),
                    style: const TextStyle(
                      color: appTextSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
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
  if (event.eventType == 'contact_follow_up_scheduled') {
    final type = event.metadata['follow_up_type']?.toString();
    final date = event.metadata['follow_up_date']?.toString();
    if (type != null && date != null) {
      final parsedDate = DateTime.tryParse(date);
      if (parsedDate == null) return 'Termin: Brak';
      final allDay =
          event.metadata['follow_up_all_day'] == true ||
          event.metadata['follow_up_all_day']?.toString() == 'true';
      if (allDay) {
        return 'Termin: ${_shortDate(parsedDate)} ${_weekdayName(parsedDate)}';
      }
      return 'Termin: ${_shortDate(parsedDate)} ${_weekdayName(parsedDate)} ${_timeOnly(TimeOfDay.fromDateTime(parsedDate))}';
    }
  }
  if (event.eventType == 'meeting_not_sold') {
    if (event.eventNote.isNotEmpty && event.eventNote != label) {
      return event.eventNote;
    }
  }
  return '';
}

String _agentIntuitionLabel(String value) {
  return _contactProcessStageLabel(value);
}

String _contactEventMeetingDateNote(ContactEvent event) {
  if (event.eventType != 'meeting_scheduled' &&
      event.eventType != 'meeting_rescheduled') {
    return '';
  }
  final date = DateTime.tryParse(
    event.metadata['contact_date']?.toString() ?? '',
  );
  final time = event.metadata['contact_time']?.toString();
  if (date == null || time == null || time.length < 5) return '';
  return 'Termin: ${_shortDate(date.toLocal())} ${time.substring(0, 5)}';
}

String _contactEventDisplayLabel(ContactEvent event) {
  if (event.eventNote.startsWith('Ustawiono liczenie')) return '';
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
  final previousIntuition = event.metadata['previous_agent_intuition'];
  final nextIntuition = event.metadata['next_agent_intuition'];
  if (event.eventType == 'contact_updated' &&
      previousIntuition != null &&
      nextIntuition != null &&
      previousIntuition != nextIntuition) {
    return 'Etykieta kontaktu: ${_agentIntuitionLabel(nextIntuition.toString())}.';
  }
  if (event.eventType == 'contact_updated') return '';

  if (event.eventType == 'meeting_scheduled') return 'Umówione spotkanie.';
  if (event.eventType == 'meeting_rescheduled') {
    return 'Ponownie umówione spotkanie.';
  }
  if (event.eventType == 'meeting_missed') return 'Spotkanie nieodbyte.';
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

String _contactEventDateText(DateTime? date) {
  if (date == null) return 'Bez daty';
  return _shortDate(date.toLocal());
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
    'realization_stage_changed' => 'Zmieniono etap realizacji.',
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
              color: appTextSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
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
            label: 'Do realizacji',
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
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 6),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
    return SizedBox(
      height: 46,
      child: filled
          ? FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: appSuccess,
                foregroundColor: Colors.white,
              ),
              child: child,
            )
          : FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: appDanger,
                foregroundColor: Colors.white,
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
              child: Center(child: Icon(icon, color: color, size: 25)),
            ),
          ),
        ),
      ),
    );
  }
}
