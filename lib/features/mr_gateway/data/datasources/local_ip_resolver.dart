import 'dart:io';
import 'package:equatable/equatable.dart';

/// Mô tả một cặp tên giao diện mạng và địa chỉ IPv4 tương ứng.
class NetworkAddressEntry extends Equatable {
  /// Tên card mạng trên hệ điều hành (ví dụ wlan0, ap0).
  final String interfaceName;

  /// Địa chỉ IPv4 gắn trên giao diện mạng đó.
  final String ipv4Address;

  const NetworkAddressEntry({
    required this.interfaceName,
    required this.ipv4Address,
  });

  @override
  List<Object?> get props => <Object?>[interfaceName, ipv4Address];
}

/// Bộ phân giải ưu tiên tìm địa chỉ IP điểm phát Wi-Fi hoặc mạng LAN nội bộ.
class LocalIpResolver {
  /// Hàm cung cấp danh sách giao diện mạng phục vụ kiểm thử đơn vị.
  final Future<List<NetworkAddressEntry>> Function()? entriesProvider;

  const LocalIpResolver({this.entriesProvider});

  /// Trả về danh sách IP ưu tiên từ Hotspot trước rồi tới LAN nội bộ.
  Future<List<String>> resolveAllCandidateIps() async {
    try {
      final List<NetworkAddressEntry> entries = await _loadEntries();
      final List<NetworkAddressEntry> validEntries = entries
          .where((NetworkAddressEntry e) =>
              !_isIgnoredVirtualInterface(e.interfaceName))
          .toList(growable: false);
      final List<String> orderedIps = _collectCandidateIps(validEntries);
      return orderedIps.isEmpty ? <String>['127.0.0.1'] : orderedIps;
    } catch (_) {
      return <String>['127.0.0.1'];
    }
  }

  /// Trả về IP điểm phát Wi-Fi nếu có, tiếp theo là IP LAN nội bộ hoặc localhost.
  Future<String> resolveHotspotOrLanIp() async {
    final List<String> candidates = await resolveAllCandidateIps();
    return candidates.first;
  }

  /// Thu thập IP theo thứ tự ưu tiên Hotspot trước, LAN sau và loại bỏ trùng lặp.
  List<String> _collectCandidateIps(List<NetworkAddressEntry> entries) {
    final Set<String> seen = <String>{};
    final List<String> result = <String>[];
    for (final NetworkAddressEntry entry in entries) {
      if (_isHotspotCandidate(entry) && seen.add(entry.ipv4Address)) {
        result.add(entry.ipv4Address);
      }
    }
    for (final NetworkAddressEntry entry in entries) {
      if (_isPrivateLanIp(entry.ipv4Address) && seen.add(entry.ipv4Address)) {
        result.add(entry.ipv4Address);
      }
    }
    return result;
  }

  /// Loại bỏ các giao diện mạng ảo, VPN hoặc dữ liệu di động không dùng cho LAN.
  bool _isIgnoredVirtualInterface(String interfaceName) {
    final String lower = interfaceName.toLowerCase().trim();
    if (lower == 'lo') {
      return true;
    }
    const List<String> ignoredTokens = <String>[
      'vgate',
      'rmnet',
      'ccmni',
      'tun',
      'tap',
      'ppp',
      'radmin',
      'tailscale',
      'docker',
      'vethernet',
      'loopback',
    ];
    for (final String token in ignoredTokens) {
      if (lower.contains(token)) {
        return true;
      }
    }
    return false;
  }

  /// Đọc danh sách giao diện IPv4 không tính loopback từ thiết bị hoặc mock.
  Future<List<NetworkAddressEntry>> _loadEntries() async {
    if (entriesProvider != null) {
      return entriesProvider!();
    }
    final List<NetworkInterface> interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    final List<NetworkAddressEntry> entries = <NetworkAddressEntry>[];
    for (final NetworkInterface networkInterface in interfaces) {
      for (final InternetAddress address in networkInterface.addresses) {
        entries.add(
          NetworkAddressEntry(
            interfaceName: networkInterface.name,
            ipv4Address: address.address,
          ),
        );
      }
    }
    return entries;
  }

  /// Kiểm tra giao diện mạng có dấu hiệu là điểm phát Wi-Fi (Hotspot) hay không.
  bool _isHotspotCandidate(NetworkAddressEntry entry) {
    final String lowerName = entry.interfaceName.toLowerCase();
    final bool hasHotspotName = lowerName.contains('ap') ||
        lowerName.contains('swlan') ||
        lowerName.contains('wlan1') ||
        lowerName.contains('softap') ||
        lowerName.contains('tether');
    final String ip = entry.ipv4Address;
    final bool hasHotspotPrefix = ip.startsWith('192.168.43.') ||
        ip.startsWith('192.168.49.') ||
        ip.startsWith('192.168.137.') ||
        ip.startsWith('172.20.10.');
    return hasHotspotName || hasHotspotPrefix;
  }

  /// Kiểm tra địa chỉ IPv4 có nằm trong dải mạng nội bộ RFC 1918 hay không.
  bool _isPrivateLanIp(String ip) {
    if (ip.startsWith('192.168.') || ip.startsWith('10.')) {
      return true;
    }
    final List<String> parts = ip.split('.');
    if (parts.length != 4 || parts[0] != '172') {
      return false;
    }
    final int? secondOctet = int.tryParse(parts[1]);
    return secondOctet != null && secondOctet >= 16 && secondOctet <= 31;
  }
}

