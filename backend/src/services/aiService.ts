interface FraudCheckInput {
  userId: string;
  amount: number;
  quantity: number;
  ip: string;
}

class AIService {
  // Simulates a LLM description generator for organizers
  async generateEventDescription(title: string, category: string): Promise<string> {
    await new Promise((resolve) => setTimeout(resolve, 1000));
    return `<h3>Welcome to ${title}!</h3>
<p>Get ready for the most anticipated <strong>${category}</strong> event of the season. Featuring a stellar lineup, state-of-the-art acoustics, and a beautiful premium setting.</p>
<h4>Why attend?</h4>
<ul>
  <li>Immersive experience with custom visual production</li>
  <li>Interactive food & beverage lounges</li>
  <li>Access to exclusive merchandise and custom meetups</li>
</ul>
<p>Hurry! Tickets sell out fast. Grab your bookings now and be part of an unforgettable experience!</p>`;
  }

  // Analyzes transaction parameters to identify potential scalpers/fraud
  detectFraud(data: FraudCheckInput): { isFlagged: boolean; riskScore: number; reason?: string } {
    let riskScore = 10; // Base risk score
    let reason = '';

    if (data.quantity > 8) {
      riskScore += 45;
      reason += 'High ticket quantity in a single transaction (Scalper warning). ';
    }
    if (data.amount > 1500) {
      riskScore += 30;
      reason += 'Transaction value exceeds high-tier threshold. ';
    }
    if (data.ip.startsWith('10.0') || data.ip === '127.0.0.1') {
      // Normal local/internal IP
    } else if (Math.random() > 0.85) {
      riskScore += 20;
      reason += 'Anomalous access location. ';
    }

    return {
      isFlagged: riskScore >= 50,
      riskScore: Math.min(riskScore, 100),
      reason: reason.trim() || undefined
    };
  }

  // Personalizes feed recommendations based on past favorites categories
  getRecommendations(favorites: string[], allEvents: any[]): any[] {
    if (favorites.length === 0) {
      // Default to sorting by date or rating
      return allEvents.slice(0, 3);
    }

    return allEvents
      .map(event => {
        let score = 0;
        if (favorites.includes(event.categoryId)) score += 50;
        if (event.price < 50) score += 10; // affordable bias
        return { event, score };
      })
      .sort((a, b) => b.score - a.score)
      .map(item => item.event)
      .slice(0, 4);
  }
}

export const aiService = new AIService();
