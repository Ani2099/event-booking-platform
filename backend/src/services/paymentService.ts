export interface PaymentResponse {
  success: boolean;
  transactionId: string;
  gateway: 'STRIPE' | 'RAZORPAY' | 'PAYPAL' | 'APPLE_PAY';
  status: 'PAID' | 'FAILED' | 'PENDING';
}

class PaymentService {
  // Simulates creating a payment intent/charge with Stripe or Razorpay
  async processPayment(
    amount: number,
    method: string,
    currency = 'USD'
  ): Promise<PaymentResponse> {
    // Artificial latency to simulate hitting a gateway
    await new Promise((resolve) => setTimeout(resolve, 800));

    const transactionId = `txn_${Math.random().toString(36).substring(2, 15).toUpperCase()}`;

    // Map the user selection to gateway
    let gateway: 'STRIPE' | 'RAZORPAY' | 'PAYPAL' | 'APPLE_PAY' = 'STRIPE';
    if (['UPI', 'Paytm', 'PhonePe', 'Razorpay'].includes(method)) {
      gateway = 'RAZORPAY';
    } else if (method === 'PayPal') {
      gateway = 'PAYPAL';
    } else if (method === 'Apple Pay') {
      gateway = 'APPLE_PAY';
    }

    // High amount trigger for mock fraud detection demo
    const status = amount > 10000 ? 'PENDING' : 'PAID';

    return {
      success: status === 'PAID',
      transactionId,
      gateway,
      status
    };
  }

  async refundPayment(transactionId: string): Promise<boolean> {
    await new Promise((resolve) => setTimeout(resolve, 500));
    console.log(`[Payment Refund] Successfully processed refund for ${transactionId}`);
    return true;
  }
}

export const paymentService = new PaymentService();
