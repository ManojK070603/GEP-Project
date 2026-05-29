import 'package:flutter/material.dart';
import '../../widgets/benefit_card.dart';

class BenefitsScreen extends StatelessWidget {
  const BenefitsScreen({super.key});

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text("Payouts & Benefits"),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: const [

            BenefitCard(
              icon: Icons.calendar_month,
              title: "Monthly Activity Allowance",
              description:
                  "₹8,000 for 25 days of field & call activity. Additional ₹8,000 if you schedule at least 12 counselling sessions.",
              color: Colors.blue,
            ),

            SizedBox(height: 16),

            BenefitCard(
              icon: Icons.school,
              title: "Conversion Bonus",
              description:
                  "₹25,000 per successful student enrollment.",
              color: Colors.green,
            ),

            SizedBox(height: 16),

            BenefitCard(
              icon: Icons.group_add,
              title: "Referral Bonus",
              description:
                  "Earn ₹5,000 for each partner referral.",
              color: Colors.purple,
            ),

            SizedBox(height: 16),

            BenefitCard(
              icon: Icons.leaderboard,
              title: "Lead Bonus",
              description:
                  "Extra incentives for generating 25, 50, 75, or 100 leads.",
              color: Colors.orange,
            ),

            SizedBox(height: 16),

            BenefitCard(
              icon: Icons.emoji_events,
              title: "Performance Rewards",
              description:
                  "Convert 3 students in a month → Earn ₹20,000 bonus.",
              color: Colors.red,
            ),
          ],
        ),
      ),
    );
  }
}