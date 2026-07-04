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
    this.showMeetingActions = true,
    this.secondaryActionIcon = Icons.delete_outline,
    this.secondaryActionLabel = 'Usuń',
    this.secondaryActionColor = appDanger,
    this.secondaryConfirmationTitle = 'Usunąć kontakt na stałe?',
    this.secondaryConfirmationMessage =
        'Kontakt zostanie usunięty z aplikacji.',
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
    required this.sortByQuality,
    required this.contactCount,
    required this.onSelectQuality,
    required this.onSelectLatest,
  });

  final bool sortByQuality;
  final int contactCount;
  final VoidCallback onSelectQuality;
  final VoidCallback onSelectLatest;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          _ContactSortButton(
            selected: sortByQuality,
            icon: Icons.star_rounded,
            label: 'Jakość',
            onTap: onSelectQuality,
          ),
          const SizedBox(width: 6),
          _ContactSortButton(
            selected: !sortByQuality,
            icon: Icons.schedule_outlined,
            label: 'Ostatnie',
            onTap: onSelectLatest,
          ),
          const Spacer(),
          _ContactCountBadge(count: contactCount),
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
      padding: const EdgeInsets.symmetric(horizontal: 10),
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
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            count.toString(),
            style: const TextStyle(
              color: appTextPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTypeOrderTabs extends StatelessWidget {
  const _ContactTypeOrderTabs({required this.onReorder});

  final Future<void> Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ContactStatus>>(
      valueListenable: _customContactStatusesNotifier,
      builder: (context, _, child) {
        final types = _statusesForStage('contact_type');
        if (types.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: types.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final type = types[index];
                return DragTarget<int>(
                  onWillAcceptWithDetails: (details) => details.data != index,
                  onAcceptWithDetails: (details) {
                    onReorder(details.data, index);
                  },
                  builder: (context, candidateData, rejectedData) {
                    return LongPressDraggable<int>(
                      data: index,
                      feedback: Material(
                        color: Colors.transparent,
                        child: _ContactTypeOrderTab(
                          label: type.label,
                          dragging: true,
                          highlighted: true,
                        ),
                      ),
                      childWhenDragging: Opacity(
                        opacity: 0.35,
                        child: _ContactTypeOrderTab(label: type.label),
                      ),
                      child: _ContactTypeOrderTab(
                        label: type.label,
                        highlighted: candidateData.isNotEmpty,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _ContactTypeOrderTab extends StatelessWidget {
  const _ContactTypeOrderTab({
    required this.label,
    this.dragging = false,
    this.highlighted = false,
  });

  final String label;
  final bool dragging;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted ? appTextPrimary : appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      elevation: dragging ? 6 : 0,
      child: Container(
        height: 34,
        constraints: const BoxConstraints(minWidth: 54, maxWidth: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: highlighted ? appTextPrimary : appBorder),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: highlighted ? Colors.white : appTextSecondary,
            fontSize: 11,
            fontWeight: highlighted ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ContactSortButton extends StatelessWidget {
  const _ContactSortButton({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? appTextPrimary : appSurfaceSoft,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 34,
          constraints: const BoxConstraints(minWidth: 76),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: selected ? appTextPrimary : appBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : appTextSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : appTextSecondary,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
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
        eventNote: 'Zmieniono typ kontaktu.',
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
    final qualityStars = _contactQualityStarsFromRaw(contact.contactQuality);
    final isWaitingContact = contact.contactNotification != null;
    final swipeEnabled = !widget.isSelectionMode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final deleteActionWidth = constraints.maxWidth * 0.3;
          final primaryActionWidth = widget.showMeetingActions ? 86.0 : 0.0;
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
              final velocity = details.primaryVelocity ?? 0;
              if (widget.showMeetingActions &&
                  (_dragOffset > 72 || velocity > 1100)) {
                setState(() {
                  _dragOffset = primaryActionWidth;
                  _leftActionsOpen = true;
                  _rightActionsOpen = false;
                });
              } else if (_dragOffset <= -deleteActionWidth ||
                  velocity < -1100) {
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
                        color: appBrand,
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
                                      _meetingCity(contact.address),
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
                                      if (!isMeetingTile) ...[
                                        const SizedBox(width: 5),
                                        _ContactQualityStars(
                                          value: qualityStars,
                                          size: 16,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (!widget.isSelectionMode) ...[
                                  const SizedBox(width: 10),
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
                                        icon: const Icon(Icons.phone_outlined),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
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
      title: 'Umówić spotkanie?',
      message: 'Kontakt zostanie przeniesiony do sekcji Umówione spotkania.',
      actionLabel: widget.primaryActionLabel,
      actionColor: appBrand,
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
        content: Text(message),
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

  String _meetingCity(String address) {
    final trimmedAddress = address.trim();
    if (trimmedAddress.isEmpty) return 'Brak miejscowości';
    final parts = trimmedAddress
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length >= 2) return parts.last;
    return parts.first;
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
          Expanded(
            child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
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
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Icon(
                index <= safeValue
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                color: index <= safeValue
                    ? const Color(0xFFF0B429)
                    : appTextSecondary,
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
    return SizedBox(
      height: 16,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.center,
              child: Container(height: 1, color: appTextSecondary),
            ),
          ),
          Container(
            padding: const EdgeInsets.only(right: 8),
            color: appBackground,
            child: Text(
              text,
              style: const TextStyle(
                color: appTextSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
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
      return _ContactTypeAddButton(label: 'Dodaj typ', onTap: onAddTap);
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
  final types = _statusesForStage('contact_type');
  if (types.isEmpty) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Dodaj najpierw typ kontaktu w ustawieniach.'),
        ),
      );
    return Future.value(null);
  }

  return showModalBottomSheet<String?>(
    context: context,
    useSafeArea: true,
    builder: (context) {
      return ValueListenableBuilder<List<ContactStatus>>(
        valueListenable: _customContactStatusesNotifier,
        builder: (context, _, child) {
          final types = _statusesForStage('contact_type');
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
                            'Typy kontaktu',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (onOpenSettings != null)
                          IconButton(
                            tooltip: 'Dodaj typ',
                            onPressed: () {
                              Navigator.of(context).pop(selectedValue);
                              onOpenSettings();
                            },
                            icon: const Icon(Icons.add),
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
                        itemCount: types.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final type = types[index];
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
            final types = _statusesForStage('contact_type');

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
                                  'Typy kontaktu',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Dodaj typ',
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  onOpenSettings();
                                },
                                icon: const Icon(Icons.add),
                              ),
                              IconButton(
                                tooltip: 'Zamknij',
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (types.isEmpty)
                            const Text(
                              'Dodaj typy kontaktów w ustawieniach.',
                              style: TextStyle(color: appTextSecondary),
                            )
                          else
                            Flexible(
                              child: ListView.separated(
                                shrinkWrap: true,
                                itemCount: types.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final type = types[index];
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
                'Dodaj typy kontaktów w ustawieniach.',
                style: TextStyle(color: appTextSecondary, fontSize: 12),
              ),
            ),
          ),
          if (selectedTypeCount == 0) ...[
            const SizedBox(width: 8),
            _ContactTypeAddButton(
              label: 'Dodaj typ',
              onTap: () => _showTypePicker(context),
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
          _ContactTypeAddButton(
            label: 'Dodaj typ',
            onTap: () => _showTypePicker(context),
          ),
      ],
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
  final itemName = stage == 'contact_type' ? 'typ' : 'status';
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
              Icon(icon, color: appSurface, size: 24),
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
  bool _isWaitingContact = false;
  bool _isEditingDetails = false;
  bool _isSaving = false;
  Timer? _autosaveTimer;
  bool _isAutosaving = false;
  bool _isContactHistoryExpanded = false;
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
    _isWaitingContact = contact.contactNotification != null;
    _contactTypes = _contactTypeValuesFromRaw(
      contact.contactType.isNotEmpty
          ? contact.contactType
          : contact.contactQuality,
    );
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
    final payload = <String, dynamic>{
      'contact_name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'address': _addressController.text.trim(),
      'status': _stageForContactStatus(_status) == 'contact'
          ? 'contact'
          : _status,
      'note': _noteController.text.trim(),
      'contact_date': null,
      'contact_time': null,
      'meeting_time': null,
      'contact_notification': _isWaitingContact
          ? (contact.contactNotification ?? DateTime.now()).toIso8601String()
          : null,
      'contact_type': _contactTypes.isEmpty
          ? null
          : _contactTypeValuesToRaw(_contactTypes),
      'contact_quality': _contactQualityRawFromStars(_contactQualityStars),
    };

    if (_stageForContactStatus(_status) == 'meeting') {
      payload.addAll({
        'contact_date': _dateOnly(_contactDate),
        'contact_time': _timeOnly(_contactTime),
        'meeting_time': _timeOnly(_contactTime),
      });
    }

    return payload;
  }

  void _queueContactDetailsAutosave() {
    if (!_isEditingDetails) return;
    _autosaveTimer?.cancel();
  }

  Future<void> _saveContactDetailsInline() async {
    if (_isAutosaving || _isSaving) return;

    final currentContact = contact;
    final payload = _contactDetailsPayload();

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
      await _logContactEvent(
        contact: updatedContact,
        eventType: 'contact_updated',
        eventNote: 'Autozapis zmian w kontakcie.',
        metadata: {
          'previous_status': currentContact.status,
          'next_status': updatedContact.status,
          'contact_date': updatedContact.contactDate?.toIso8601String(),
          'contact_time': updatedContact.contactTime,
        },
      );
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
        _isEditingDetails = false;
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

  Future<void> _changeContactQualityStars(int value) async {
    if (!_isEditingDetails) return;
    final safeValue = value.clamp(0, _maxContactQualityStars);
    setState(() => _contactQualityStars = safeValue);
  }

  Future<void> _changeWaitingContact(bool value) async {
    if (!_isEditingDetails) return;
    setState(() => _isWaitingContact = value);
  }

  Future<void> _postponeMeeting() async {
    final date = await _askPostponedDate(contact);
    if (!mounted) return;

    if (date == null) {
      await _updateContact(
        {
          'status': 'postponed',
          'contact_notification': DateTime.now()
              .add(const Duration(hours: 4))
              .toIso8601String(),
          'note': _mergeNote(
            'Przełożone: ustalić nowy termin przed zamknięciem cyklu.',
          ),
        },
        eventType: 'meeting_postponed',
        eventNote: 'Spotkanie przełożone bez nowego terminu.',
        eventMetadata: {
          if (contact.contactDate != null)
            'previous_contact_date': _dateOnly(contact.contactDate!),
          'contact_time': _timeOnly(_contactTime),
        },
      );
      return;
    }

    await _updateContact(
      {
        'status': 'scheduled_meeting',
        'contact_date': _dateOnly(date),
        'contact_time': _timeOnly(_contactTime),
        'meeting_time': _timeOnly(_contactTime),
        'contact_quality': _contactQualityRawFromStars(_contactQualityStars),
        'contact_notification': null,
        'note': _mergeNote(
          'Przełożone na ${_shortDate(date)} (${_weekdayName(date)}).',
        ),
      },
      eventType: 'meeting_rescheduled',
      eventNote: 'Spotkanie przełożone na ${_shortDate(date)}.',
      eventMetadata: {
        'contact_date': _dateOnly(date),
        if (contact.contactDate != null)
          'previous_contact_date': _dateOnly(contact.contactDate!),
        'contact_time': _timeOnly(_contactTime),
      },
    );
  }

  Future<DateTime?> _askPostponedDate(Contact contact) {
    return _askPostponedDateFromPreset(context, contact);
  }

  Future<void> _finishNotSold() async {
    await _finishNotSoldMeetingFromDashboard(context, contact);
    if (!mounted) return;
    Navigator.of(context).pop();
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
      eventNote: 'Spotkanie nieodbyte przeniesione do archiwum.',
    );
    if (!mounted) return;
    Navigator.of(context).pop(_latestSavedContact);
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
    if (!_isEditingDetails) return;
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
    if (!_isEditingDetails) return;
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

  @override
  Widget build(BuildContext context) {
    final status = _statusByValue(_status);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final isMeeting = _stageForContactStatus(_status) == 'meeting';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 24),
      child: SingleChildScrollView(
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
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: _ContactQualityStars(
                              value: _contactQualityStars,
                              onChanged: _changeContactQualityStars,
                              size: 22,
                              showEmptyStars: true,
                            ),
                          ),
                        ],
                      ),
                      if (isMeeting &&
                          contact.contactDate != null &&
                          contact.contactTime.isNotEmpty)
                        const SizedBox(height: 4),
                      if (isMeeting &&
                          contact.contactDate != null &&
                          contact.contactTime.isNotEmpty)
                        Text(
                          _displayDateTime(
                            contact.contactDate!,
                            contact.contactTime,
                          ),
                          style: const TextStyle(
                            color: appTextSecondary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Do przeczekania',
                      onPressed: _isEditingDetails
                          ? () => _changeWaitingContact(!_isWaitingContact)
                          : null,
                      icon: Icon(
                        Icons.schedule_outlined,
                        color: _isWaitingContact
                            ? appTextPrimary
                            : appTextSecondary.withValues(alpha: 0.45),
                      ),
                    ),
                    IconButton(
                      tooltip: _isEditingDetails ? 'Zapisz' : 'Edytuj',
                      onPressed: _isSaving
                          ? null
                          : () {
                              if (_isEditingDetails) {
                                unawaited(_saveContactDetailsInline());
                              } else {
                                setState(() => _isEditingDetails = true);
                              }
                            },
                      icon: Icon(
                        _isEditingDetails ? Icons.check : Icons.edit,
                        color: appTextPrimary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zamknij',
                      onPressed: () async {
                        if (!context.mounted) return;
                        Navigator.of(context).pop(_latestSavedContact);
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (_phoneController.text.trim().isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _callPhone(context, _phoneController.text.trim()),
                      icon: const Icon(Icons.phone),
                      label: const Text('Zadzwoń'),
                    ),
                  ),
                if (_phoneController.text.trim().isNotEmpty &&
                    _addressController.text.trim().isNotEmpty)
                  const SizedBox(width: 10),
                if (_addressController.text.trim().isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _openMap(context, _addressController.text.trim()),
                      icon: const Icon(Icons.home),
                      label: const Text('Nawiguj'),
                    ),
                  ),
              ],
            ),
            if (!isMeeting) ...[
              const SizedBox(height: 10),
              const _ContactDetailsSectionTitle('Typ kontaktu'),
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
            if (widget.allowMeetingActions) ...[
              const SizedBox(height: 12),
              _MeetingActionPanel(
                onSold: _finishSignedContract,
                onNotSold: _finishNotSold,
                onPostpone: _postponeMeeting,
                onMissed: _finishMissedMeeting,
              ),
            ],
            const SizedBox(height: 18),
            const _ContactDetailsSectionTitle('Dane kontaktu'),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              readOnly: !_isEditingDetails,
              decoration: const InputDecoration(hintText: 'Imię i nazwisko'),
              onChanged: (_) {
                setState(() {});
                _queueContactDetailsAutosave();
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              readOnly: !_isEditingDetails,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: 'Nr telefonu'),
              onChanged: (_) {
                setState(() {});
                _queueContactDetailsAutosave();
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _addressController,
              readOnly: !_isEditingDetails,
              decoration: const InputDecoration(hintText: 'Adres'),
              onChanged: (_) {
                setState(() {});
                _queueContactDetailsAutosave();
              },
            ),
            if (isMeeting) ...[
              const SizedBox(height: 12),
              _MeetingFields(
                date: _contactDate,
                time: _contactTime,
                onPickDate: _isEditingDetails ? _pickContactDate : null,
                onPickTime: _isEditingDetails ? _pickContactTime : null,
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              readOnly: !_isEditingDetails,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(hintText: 'Uwagi / notatki'),
              onChanged: (_) => _queueContactDetailsAutosave(),
            ),
            if (_isAutosaving) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(minHeight: 2),
            ],
            const SizedBox(height: 18),
            _ContactHistoryToggle(
              expanded: _isContactHistoryExpanded,
              onTap: () {
                setState(() {
                  _isContactHistoryExpanded = !_isContactHistoryExpanded;
                });
              },
            ),
            if (_isContactHistoryExpanded) ...[
              const SizedBox(height: 6),
              _ContactEventsTimeline(contactId: contact.id),
            ],
          ],
        ),
      ),
    );
  }
}

class _ContactHistoryToggle extends StatelessWidget {
  const _ContactHistoryToggle({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Row(
        children: [
          const Expanded(
            child: _ContactDetailsSectionTitle('Historia zdarzeń kontaktu'),
          ),
          const SizedBox(width: 8),
          Icon(
            expanded
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded,
            color: appTextSecondary,
          ),
        ],
      ),
    );
  }
}

class _ContactEventsTimeline extends StatelessWidget {
  const _ContactEventsTimeline({required this.contactId});

  final String contactId;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ContactEvent>>(
      future: _fetchContactEvents(contactId),
      builder: (context, snapshot) {
        final events = snapshot.data ?? const <ContactEvent>[];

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
              else if (events.isEmpty)
                const Text(
                  'Historia zacznie się zapisywać od kolejnych akcji.',
                  style: TextStyle(color: appTextSecondary, fontSize: 12),
                )
              else
                for (final event in events) _ContactEventRow(event: event),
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
        final events = snapshot.data ?? const <ContactEvent>[];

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
                for (final event in events) _ContactEventRow(event: event),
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
  const _ContactEventRow({required this.event});

  final ContactEvent event;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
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
                Text(
                  _contactEventTimeText(event.createdAt),
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  event.eventNote.isEmpty
                      ? _contactEventFallbackLabel(event.eventType)
                      : event.eventNote,
                  style: const TextStyle(
                    color: appTextPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _contactEventTimeText(DateTime? date) {
  if (date == null) return 'Bez daty';
  final local = date.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${_shortDate(local)} $hour:$minute';
}

String _contactEventFallbackLabel(String eventType) {
  return switch (eventType) {
    'contact_created' => 'Utworzono kontakt.',
    'contact_updated' => 'Zaktualizowano kontakt.',
    'contact_type_changed' => 'Zmieniono typ kontaktu.',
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
          child: _MeetingQuickActionTile(
            label: 'Sprzedane',
            icon: Icons.check_circle_outline,
            color: appSuccess,
            onTap: onSold,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MeetingQuickActionTile(
            label: 'Nie sprzedane',
            icon: Icons.warning_amber_rounded,
            color: const Color(0xFFF0A202),
            onTap: onNotSold,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MeetingQuickActionTile(
            label: 'Przełożone',
            icon: Icons.redo_rounded,
            color: appInfo,
            onTap: onPostpone,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MeetingQuickActionTile(
            label: 'Nieodbyte',
            icon: Icons.cancel_outlined,
            color: appDanger,
            onTap: onMissed,
          ),
        ),
      ],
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
