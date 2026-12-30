import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/extensions/vpn_location.dart';
import 'package:mysterium_vpn/models/models.dart';

void main() {
  const texas = VPNLocation(
    id: 'texas',
    ipType: IPType.datacenter,
    translations: {},
    countryCode: 'US',
  );
  const us = VPNLocation(id: 'US', ipType: IPType.datacenter, translations: {}, countryCode: 'US');

  group('covers', () {
    test('a location covers itself', () {
      expect(texas.covers(texas), isTrue);
    });

    test('a country covers a city inside it', () {
      // The recents chip and the map tap guard both lean on this.
      expect(us.covers(texas), isTrue);
    });

    test('a city does not cover its country', () {
      expect(texas.covers(us), isFalse);
    });

    test('coverage does not cross IP types', () {
      const residentialUs = VPNLocation(
        id: 'US',
        ipType: IPType.residential,
        translations: {},
        countryCode: 'US',
      );
      expect(residentialUs.covers(texas), isFalse);
    });

    test('a country does not cover another country', () {
      const france = VPNLocation(
        id: 'FR',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'FR',
      );
      expect(france.covers(texas), isFalse);
    });

    test('nothing covers null', () {
      expect(us.covers(null), isFalse);
    });
  });

  group('closestOf', () {
    VPNLocation city(String id, {double? lat, double? lng, int? nodes}) => VPNLocation(
      id: id,
      ipType: IPType.datacenter,
      translations: const {},
      countryCode: 'US',
      coordinates: lat == null ? null : LatLng(lat, lng!),
      nodeCount: nodes,
    );
    final dallas = city('dallas', lat: 32.8, lng: -96.8);
    final houston = city('houston', lat: 29.8, lng: -95.4, nodes: 1);
    final seattle = city('seattle', lat: 47.6, lng: -122.3, nodes: 90);
    final unplaced = city('unplaced', nodes: 50);

    test('is the nearest one, however few servers it has', () {
      expect(dallas.closestOf([seattle, unplaced, houston]), houston);
    });

    test('is measured across the date line', () {
      final fiji = city('fiji', lat: -17.7, lng: 178);
      final samoa = city('samoa', lat: -13.8, lng: -172);
      final perth = city('perth', lat: -31.9, lng: 115.9);
      expect(fiji.closestOf([perth, samoa]), samoa);
    });

    test('is the largest one when there is nothing to measure', () {
      expect(city('nowhere').closestOf([houston, seattle, unplaced]), seattle);
      expect(dallas.closestOf([city('small', nodes: 2), unplaced]), unplaced);
    });

    test('is null among none', () {
      expect(dallas.closestOf([]), isNull);
    });
  });
}
