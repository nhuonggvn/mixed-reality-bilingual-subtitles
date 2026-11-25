import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/datasources/local_ip_resolver.dart';

void main() {
  group('LocalIpResolver', () {
    test('Ưu tiên IP Hotspot khi tồn tại đồng thời nhiều card mạng', () async {
      final LocalIpResolver resolver = LocalIpResolver(
        entriesProvider: () async => const <NetworkAddressEntry>[
          NetworkAddressEntry(
            interfaceName: 'wlan0',
            ipv4Address: '192.168.1.15',
          ),
          NetworkAddressEntry(
            interfaceName: 'ap0',
            ipv4Address: '192.168.43.1',
          ),
        ],
      );

      final String resolvedIp = await resolver.resolveHotspotOrLanIp();
      expect(resolvedIp, '192.168.43.1');
    });

    test('Chọn đúng IP LAN nội bộ thuộc dải 192.168, 172.16 hoặc 10.0', () async {
      const List<String> lanSamples = <String>[
        '192.168.1.20',
        '172.16.0.5',
        '10.0.0.2',
      ];
      for (final String expectedIp in lanSamples) {
        final LocalIpResolver resolver = LocalIpResolver(
          entriesProvider: () async => <NetworkAddressEntry>[
            NetworkAddressEntry(
              interfaceName: 'eth0',
              ipv4Address: expectedIp,
            ),
          ],
        );
        final String resolvedIp = await resolver.resolveHotspotOrLanIp();
        expect(resolvedIp, expectedIp);
      }
    });

    test('Trả về 127.0.0.1 khi danh sách rỗng hoặc hàm cung cấp gặp lỗi', () async {
      final LocalIpResolver emptyResolver = LocalIpResolver(
        entriesProvider: () async => const <NetworkAddressEntry>[],
      );
      final LocalIpResolver errorResolver = LocalIpResolver(
        entriesProvider: () async => throw Exception('Không đọc được card mạng'),
      );

      expect(await emptyResolver.resolveHotspotOrLanIp(), '127.0.0.1');
      expect(await errorResolver.resolveHotspotOrLanIp(), '127.0.0.1');
    });

    test('resolveAllCandidateIps lọc card ảo và ưu tiên Hotspot trước LAN', () async {
      final LocalIpResolver resolver = LocalIpResolver(
        entriesProvider: () async => const <NetworkAddressEntry>[
          NetworkAddressEntry(interfaceName: 'vgate0', ipv4Address: '10.255.0.1'),
          NetworkAddressEntry(interfaceName: 'tun0', ipv4Address: '10.8.0.2'),
          NetworkAddressEntry(interfaceName: 'rmnet_data2', ipv4Address: '10.12.34.56'),
          NetworkAddressEntry(interfaceName: 'radmin0', ipv4Address: '26.10.20.30'),
          NetworkAddressEntry(interfaceName: 'wlan0', ipv4Address: '192.168.1.159'),
          NetworkAddressEntry(interfaceName: 'wlan1', ipv4Address: '10.182.247.186'),
        ],
      );

      final List<String> candidates = await resolver.resolveAllCandidateIps();
      expect(candidates, <String>['10.182.247.186', '192.168.1.159']);
    });
  });
}
