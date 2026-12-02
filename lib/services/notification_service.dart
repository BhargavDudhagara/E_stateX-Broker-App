import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _collection = 'notifications';

  // Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        print('Notification tapped: ${response.payload}');
      },
    );

    // Create notification channel for Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      description: 'This channel is used for important notifications.',
      importance: Importance.high,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  // Send notification to all users
  Future<void> sendNotificationToAll({
    required String title,
    required String body,
  }) async {
    try {
      await _firestore.collection(_collection).add({
        'title': title,
        'body': body,
        'sentAt': FieldValue.serverTimestamp(),
        'target': 'all',
        'readBy': [],
      });
    } catch (e) {
      throw Exception('Failed to send notification: $e');
    }
  }

  // Send notification to specific user
  Future<void> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
  }) async {
    try {
      await _firestore.collection(_collection).add({
        'title': title,
        'body': body,
        'sentAt': FieldValue.serverTimestamp(),
        'target': userId,
        'readBy': [],
      });
    } catch (e) {
      throw Exception('Failed to send notification: $e');
    }
  }

  // Get notifications for current user
  Stream<QuerySnapshot> getUserNotifications(String userId) {
    return _firestore
        .collection(_collection)
        .where('target', whereIn: ['all', userId])
        .orderBy('sentAt', descending: true)
        .snapshots();
  }

  // Mark notification as read
  Future<void> markAsRead(String notificationId, String userId) async {
    await _firestore.collection(_collection).doc(notificationId).update({
      'readBy': FieldValue.arrayUnion([userId]),
    });
  }

  // Initialize FCM
  Future<void> initialize() async {
    // Initialize local notifications first
    await _initializeLocalNotifications();

    // Request permission
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User granted permission');
    } else {
      print('User declined or has not accepted permission');
    }

    // Get FCM token
    try {
      String? token = await _messaging.getToken();
      print('FCM Token: $token');

      if (token == null) {
        print('FCM Token is null - this is the problem!');
      }
    } catch (e) {
      print('Error getting FCM token: $e');
    }

    // Subscribe to all_users topic
    try {
      await _messaging.subscribeToTopic('all_users');
      print('Subscribed to all_users topic successfully');
    } catch (e) {
      print('Error subscribing to topic: $e');
    }

    // Listen to token refresh
    _messaging.onTokenRefresh.listen((newToken) {
      print('FCM Token refreshed: $newToken');
      // TODO: Save token to Firestore for the user
    });
  }

  // Show local notification for foreground messages
  Future<void> showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    final android = message.notification?.android;

    if (notification != null && android != null) {
      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
        'high_importance_channel',
        'High Importance Notifications',
        channelDescription: 'This channel is used for important notifications.',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: false,
      );

      const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
      );

      await _localNotifications.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: platformChannelSpecifics,
        payload: message.data.toString(),
      );
    }
  }
}
