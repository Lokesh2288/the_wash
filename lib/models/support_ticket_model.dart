import 'package:cloud_firestore/cloud_firestore.dart';
import 'booking_model.dart';
import 'support_agent_model.dart';

/// ---------------------------------------------------------------------------
/// Ticket Status
/// ---------------------------------------------------------------------------

enum SupportTicketStatus {
  open,
  assigned,
  inProgress,
  waitingForCustomer,
  resolved,
  closed,
}

/// ---------------------------------------------------------------------------
/// Ticket Priority
/// ---------------------------------------------------------------------------

enum SupportTicketPriority {
  low,
  medium,
  high,
  critical,
}

class SupportStatusHistory {
  final SupportTicketStatus status;
  final Timestamp changedAt;
  final String? changedBy;
  final String? note;

  const SupportStatusHistory({
    required this.status,
    required this.changedAt,
    this.changedBy,
    this.note,
  });

  factory SupportStatusHistory.fromMap(Map<String, dynamic> map) {
    return SupportStatusHistory(
      status: SupportTicketStatus.values.firstWhere(
            (e) => e.name == map['status'],
        orElse: () => SupportTicketStatus.open,
      ),
      changedAt: map['changedAt'] as Timestamp,
      changedBy: map['changedBy'],
      note: map['note'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'status': status.name,
      'changedAt': changedAt,
      'changedBy': changedBy,
      'note': note,
    };
  }
}

class SupportTicketModel {

  final String id;
  final String ticketNumber;

  final String userId;

  /// Optional
  final String? bookingId;

  /// Optional
  final String? bookingNumber;

  final String category;

  final String categoryName;

  final String subject;

  final String description;

  final List<String> attachments;

  final SupportTicketPriority priority;

  final SupportTicketStatus status;

  /// Admin UID
  final String? assignedTo;
  final String? assignedAgentName;
  final String? assignedAgentPhone;

  /// Customer Name (Snapshot)
  final String? customerName;

  /// Customer Phone (Snapshot)
  final String? customerPhone;

  final List<SupportStatusHistory> statusHistory;

  final Timestamp? createdAt;

  final Timestamp? updatedAt;

  final Timestamp? closedAt;

  // UI Helpers (Virtual fields)
  final SupportAgentModel? assignedAgent;
  final BookingModel? booking;

  bool get isClosed =>
      status == SupportTicketStatus.closed;

  bool get isOpen =>
      status == SupportTicketStatus.open;

  bool get isResolved =>
      status == SupportTicketStatus.resolved;

  bool get canClose =>
      !isClosed;

  bool get canReopen =>
      isClosed;

  const SupportTicketModel({
    required this.id,
    required this.ticketNumber,
    required this.userId,
    this.bookingId,
    this.bookingNumber,
    required this.category,
    required this.categoryName,
    required this.subject,
    required this.description,
    required this.attachments,
    required this.priority,
    required this.status,
    this.assignedTo,
    this.assignedAgentName,
    this.assignedAgentPhone,
    this.customerName,
    this.customerPhone,
    this.statusHistory = const [],
    this.createdAt,
    this.updatedAt,
    this.closedAt,
    this.assignedAgent,
    this.booking,
  });

  factory SupportTicketModel.empty() {
    return const SupportTicketModel(
      id: '',
      ticketNumber: '',
      userId: '',
      bookingId: null,
      bookingNumber: null,
      category: '',
      categoryName: '',
      subject: '',
      description: '',
      attachments: [],
      priority: SupportTicketPriority.medium,
      status: SupportTicketStatus.open,
      assignedTo: null,
      assignedAgentName: null,
      assignedAgentPhone: null,
      customerName: null,
      customerPhone: null,
      statusHistory: [],
      createdAt: null,
      updatedAt: null,
      closedAt: null,
    );
  }

  factory SupportTicketModel.fromDocument(
      DocumentSnapshot<Map<String, dynamic>> doc,) {
    return SupportTicketModel.fromMap(
      doc.data(),
      id: doc.id,
    );
  }

  factory SupportTicketModel.fromMap(Map<String, dynamic>? map, {
    String id = '',
  }) {
    if (map == null) {
      return SupportTicketModel.empty();
    }

    return SupportTicketModel(
      id: id,
      ticketNumber: map['ticketNumber'] ?? '',
      userId: map['userId'] ?? '',
      bookingId: map['bookingId'],
      bookingNumber: map['bookingNumber'],
      category: map['category'] ?? '',
      categoryName: map['categoryName'] ?? '',
      subject: map['subject'] ?? '',
      description: map['description'] ?? '',
      attachments:
      List<String>.from(map['attachments'] ?? const []),
      priority: _priorityFromString(
        map['priority'],
      ),
      status: _statusFromString(
        map['status'],
      ),
      assignedTo: map['assignedTo'],
      assignedAgentName: map['assignedAgentName'],
      assignedAgentPhone: map['assignedAgentPhone'],
      customerName: map['customerName'],
      customerPhone: map['customerPhone'],
      statusHistory: (map['statusHistory'] as List? ?? [])
          .map((e) =>
          SupportStatusHistory.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      createdAt: map['createdAt'] as Timestamp?,
      updatedAt: map['updatedAt'] as Timestamp?,
      closedAt: map['closedAt'] as Timestamp?,
      assignedAgent: map['assignedAgent'] != null
          ? null // SupportAgent mapping would go here if nested
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ticketNumber': ticketNumber,
      'userId': userId,
      'bookingId': bookingId,
      'bookingNumber': bookingNumber,
      'category': category,
      'categoryName': categoryName,
      'subject': subject,
      'description': description,
      'attachments': attachments,
      'priority': priority.name,
      'status': status.name,
      'assignedTo': assignedTo,
      'assignedAgentName': assignedAgentName,
      'assignedAgentPhone': assignedAgentPhone,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'statusHistory': statusHistory.map((e) => e.toMap()).toList(),
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'closedAt': closedAt,
    };
  }

  SupportTicketModel copyWith({
    String? id,
    String? ticketNumber,
    String? userId,
    String? bookingId,
    String? bookingNumber,
    String? category,
    String? categoryName,
    String? subject,
    String? description,
    List<String>? attachments,
    SupportTicketPriority? priority,
    SupportTicketStatus? status,
    String? assignedTo,
    String? assignedAgentName,
    String? assignedAgentPhone,
    String? customerName,
    String? customerPhone,
    List<SupportStatusHistory>? statusHistory,
    Timestamp? createdAt,
    Timestamp? updatedAt,
    Timestamp? closedAt,
    SupportAgentModel? assignedAgent,
    BookingModel? booking,
  }) {
    return SupportTicketModel(
      id: id ?? this.id,
      ticketNumber: ticketNumber ?? this.ticketNumber,
      userId: userId ?? this.userId,
      bookingId: bookingId ?? this.bookingId,
      bookingNumber: bookingNumber ?? this.bookingNumber,
      category: category ?? this.category,
      categoryName: categoryName ?? this.categoryName,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      attachments: attachments ?? this.attachments,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      assignedTo: assignedTo ?? this.assignedTo,
      assignedAgentName: assignedAgentName ?? this.assignedAgentName,
      assignedAgentPhone: assignedAgentPhone ?? this.assignedAgentPhone,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      statusHistory: statusHistory ?? this.statusHistory,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      closedAt: closedAt ?? this.closedAt,
      assignedAgent: assignedAgent ?? this.assignedAgent,
      booking: booking ?? this.booking,
    );
  }

  static SupportTicketPriority _priorityFromString(dynamic value,) {
    return SupportTicketPriority.values.firstWhere(
          (e) => e.name == value,
      orElse: () => SupportTicketPriority.medium,
    );
  }

  static SupportTicketStatus _statusFromString(dynamic value,) {
    return SupportTicketStatus.values.firstWhere(
          (e) => e.name == value,
      orElse: () => SupportTicketStatus.open,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is SupportTicketModel && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'SupportTicketModel('
        'ticketNumber: $ticketNumber, '
        'status: ${status.name}, '
        'priority: ${priority.name}, '
        'category: $category'
        ')';
  }
}
