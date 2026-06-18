class PaymentService {
  // Simulated Payment Service
  // This simulates payment processing for testing
  // Can be easily replaced with real payment gateway later

  static Future<Map<String, dynamic>> processPayment({
    required double amount,
    required String method,
    required String orgId,
    required String userId,
    required String userName,
    required String userEmail,
    required String userMobile,
  }) async {
    try {
      // Simulate payment processing delay (like real payment gateway)
      await Future.delayed(const Duration(seconds: 2));

      // Simulate 95% success rate (for realistic testing)
      final random = DateTime.now().millisecondsSinceEpoch % 100;
      final isSuccess = random < 95; // 95% success rate

      if (isSuccess) {
        // Generate realistic transaction ID
        final transactionId = '${method.toUpperCase()}_${DateTime.now().millisecondsSinceEpoch}';
        
        // Simulate payment gateway response
        return {
          'success': true,
          'status': 'completed',
          'transaction_id': transactionId,
          'message': 'Payment successful (simulated)',
          'payment_method': method,
          'amount': amount,
          'timestamp': DateTime.now().toIso8601String(),
        };
      } else {
        // Simulate occasional payment failure (5% of the time)
        return {
          'success': false,
          'status': 'failed',
          'message': 'Payment failed: Insufficient funds (simulated)',
          'payment_method': method,
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Payment error: $e',
      };
    }
  }

  // This method can be used later for real payment gateway integration
  // Just replace the implementation when you have real credentials
  static Future<Map<String, dynamic>> processRealPayment({
    required double amount,
    required String method,
    required String orgId,
    required String userId,
    required String userName,
    required String userEmail,
    required String userMobile,
  }) async {
    // TODO: Implement real payment gateway here
    // For JazzCash/EasyPaisa/PayFast integration
    
    // For now, use simulated payment
    return await processPayment(
      amount: amount,
      method: method,
      orgId: orgId,
      userId: userId,
      userName: userName,
      userEmail: userEmail,
      userMobile: userMobile,
    );
  }
}
