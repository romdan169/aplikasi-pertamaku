import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/user_profile.dart';
import '../../../services/profile_service.dart';

class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({
    super.key,
    required this.profile,
    this.radius = 20,
    this.backgroundColor,
    this.textColor,
    this.localBytes,
    this.forceEmpty = false,
    this.showEditBadge = false,
  });

  final UserProfile profile;
  final double radius;
  final Color? backgroundColor;
  final Color? textColor;
  final Uint8List? localBytes;
  final bool forceEmpty;
  final bool showEditBadge;

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  final _service = ProfileService();
  String? _resolvedUrl;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _syncUrl();
  }

  @override
  void didUpdateWidget(covariant ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.fotoUrl != widget.profile.fotoUrl ||
        oldWidget.forceEmpty != widget.forceEmpty ||
        oldWidget.localBytes != widget.localBytes) {
      _syncUrl();
    }
  }

  Future<void> _syncUrl() async {
    final mySeq = ++_seq;
    if (widget.forceEmpty || widget.localBytes != null) {
      if (mounted) setState(() => _resolvedUrl = null);
      return;
    }
    final raw = widget.profile.fotoUrl?.trim() ?? '';
    if (raw.isEmpty) {
      if (mounted) setState(() => _resolvedUrl = null);
      return;
    }
    final url = await _service.resolveAvatarUrl(raw);
    if (!mounted || mySeq != _seq) return;
    setState(() => _resolvedUrl = url);
  }

  Widget _buildInitials() {
    return Container(
      width: widget.radius * 2,
      height: widget.radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.backgroundColor ?? widget.profile.role.badgeBg,
      ),
      alignment: Alignment.center,
      child: Text(
        widget.profile.initials,
        style: TextStyle(
          fontSize: widget.radius * 0.68,
          fontWeight: FontWeight.w800,
          color: widget.textColor ?? widget.profile.role.badgeFg,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.radius * 2;
    Widget avatar;
    if (widget.localBytes != null) {
      avatar = ClipOval(
        child: Image.memory(
          widget.localBytes!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildInitials(),
        ),
      );
    } else if (!widget.forceEmpty &&
        _resolvedUrl != null &&
        _resolvedUrl!.isNotEmpty) {
      avatar = ClipOval(
        child: Image.network(
          _resolvedUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildInitials(),
        ),
      );
    } else {
      avatar = _buildInitials();
    }

    if (!widget.showEditBadge) {
      return SizedBox(width: size, height: size, child: avatar);
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.violetDark,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 14,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
