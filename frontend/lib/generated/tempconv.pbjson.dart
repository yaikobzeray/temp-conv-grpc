//
//  Generated code. Do not modify.
//  source: tempconv.proto
//
// @dart = 2.12

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_final_fields
// ignore_for_file: unnecessary_import, unnecessary_this, unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use conversionRequestDescriptor instead')
const ConversionRequest$json = {
  '1': 'ConversionRequest',
  '2': [
    {'1': 'temperature', '3': 1, '4': 1, '5': 1, '10': 'temperature'},
  ],
};

/// Descriptor for `ConversionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversionRequestDescriptor = $convert.base64Decode(
    'ChFDb252ZXJzaW9uUmVxdWVzdBIgCgt0ZW1wZXJhdHVyZRgBIAEoAVILdGVtcGVyYXR1cmU=');

@$core.Deprecated('Use conversionResponseDescriptor instead')
const ConversionResponse$json = {
  '1': 'ConversionResponse',
  '2': [
    {'1': 'temperature', '3': 1, '4': 1, '5': 1, '10': 'temperature'},
    {'1': 'from_unit', '3': 2, '4': 1, '5': 9, '10': 'fromUnit'},
    {'1': 'to_unit', '3': 3, '4': 1, '5': 9, '10': 'toUnit'},
    {'1': 'formula', '3': 4, '4': 1, '5': 9, '10': 'formula'},
  ],
};

/// Descriptor for `ConversionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversionResponseDescriptor = $convert.base64Decode(
    'ChJDb252ZXJzaW9uUmVzcG9uc2USIAoLdGVtcGVyYXR1cmUYASABKAFSC3RlbXBlcmF0dXJlEh'
    'sKCWZyb21fdW5pdBgCIAEoCVIIZnJvbVVuaXQSFwoHdG9fdW5pdBgDIAEoCVIGdG9Vbml0EhgK'
    'B2Zvcm11bGEYBCABKAlSB2Zvcm11bGE=');

@$core.Deprecated('Use healthCheckRequestDescriptor instead')
const HealthCheckRequest$json = {
  '1': 'HealthCheckRequest',
};

/// Descriptor for `HealthCheckRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List healthCheckRequestDescriptor = $convert.base64Decode(
    'ChJIZWFsdGhDaGVja1JlcXVlc3Q=');

@$core.Deprecated('Use healthCheckResponseDescriptor instead')
const HealthCheckResponse$json = {
  '1': 'HealthCheckResponse',
  '2': [
    {'1': 'status', '3': 1, '4': 1, '5': 9, '10': 'status'},
    {'1': 'version', '3': 2, '4': 1, '5': 9, '10': 'version'},
  ],
};

/// Descriptor for `HealthCheckResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List healthCheckResponseDescriptor = $convert.base64Decode(
    'ChNIZWFsdGhDaGVja1Jlc3BvbnNlEhYKBnN0YXR1cxgBIAEoCVIGc3RhdHVzEhgKB3ZlcnNpb2'
    '4YAiABKAlSB3ZlcnNpb24=');

