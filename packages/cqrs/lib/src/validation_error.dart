import 'package:equatable/equatable.dart';

/// A validation error.
class const ValidationError(
  /// Code of the validation error.
  final int code,

  /// Message describing the validation error.
  final String message,

  /// Path to the property which caused the error.
  final String propertyName,
) with Equatable {
  /// Creates a [ValidationError] from [code], [message], and [propertyName].
  this;

  /// Creates a [ValidationError] from JSON.
  new fromJson(Map<String, dynamic> json)
    : this(
        json['ErrorCode'] as int,
        json['ErrorMessage'] as String,
        json['PropertyName'] as String,
      );

  /// Serializes this [ValidationError] to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'ErrorCode': code,
    'ErrorMessage': message,
    'PropertyName': propertyName,
  };

  @override
  String toString() => '[$propertyName] $code: $message';

  @override
  List<Object?> get props => [code, message, propertyName];
}
