import 'package:flutter/material.dart';
import '../models/ai_model.dart';
import '../utils/token_counter.dart';

/// Widget to display token usage and cost information
class TokenCostDisplay extends StatelessWidget {
  final AIModel model;
  final int inputTokens;
  final int outputTokens;
  final bool compact;

  const TokenCostDisplay({
    super.key,
    required this.model,
    required this.inputTokens,
    required this.outputTokens,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final totalTokens = inputTokens + outputTokens;
    final cost = model.calculateCost(
      inputTokens: inputTokens,
      outputTokens: outputTokens,
    );
    final usagePercent = model.getContextUsagePercentage(totalTokens);
    final warningLevel = TokenCounter.getUsageWarningLevel(
      totalTokens,
      model.contextWindow,
    );

    if (compact) {
      return _buildCompactView(context, totalTokens, cost, usagePercent);
    }

    return _buildFullView(
      context,
      totalTokens,
      cost,
      usagePercent,
      warningLevel,
    );
  }

  Widget _buildCompactView(
    BuildContext context,
    int totalTokens,
    double cost,
    double usagePercent,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.memory,
            size: 14,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(width: 4),
          Text(
            TokenCounter.formatTokenCount(totalTokens),
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.attach_money,
            size: 14,
            color: Theme.of(context).primaryColor,
          ),
          Text(
            model.formatCost(
              inputTokens: inputTokens,
              outputTokens: outputTokens,
            ),
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullView(
    BuildContext context,
    int totalTokens,
    double cost,
    double usagePercent,
    String warningLevel,
  ) {
    final usageColor = Color(
      TokenCounter.getUsageColor(totalTokens, model.contextWindow),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            children: [
              Icon(
                Icons.analytics_outlined,
                size: 16,
                color: Theme.of(context).primaryColor,
              ),
              const SizedBox(width: 8),
              Text(
                'Usage Statistics',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Token breakdown
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  context,
                  'Input',
                  TokenCounter.formatTokenCount(inputTokens),
                  Icons.arrow_upward,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatItem(
                  context,
                  'Output',
                  TokenCounter.formatTokenCount(outputTokens),
                  Icons.arrow_downward,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatItem(
                  context,
                  'Total',
                  TokenCounter.formatTokenCount(totalTokens),
                  Icons.memory,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Context usage bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Context Usage',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                  Text(
                    '${usagePercent.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: usageColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: usagePercent / 100,
                  backgroundColor: Colors.grey.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(usageColor),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${TokenCounter.formatTokenCount(totalTokens)} / ${TokenCounter.formatTokenCount(model.contextWindow)}',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Cost display
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.attach_money,
                  size: 16,
                  color: Theme.of(context).primaryColor,
                ),
                const SizedBox(width: 8),
                Text(
                  'Estimated Cost: ',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[700],
                  ),
                ),
                Text(
                  model.formatCost(
                    inputTokens: inputTokens,
                    outputTokens: outputTokens,
                  ),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
          ),

          // Warning message if usage is high
          if (warningLevel == 'warning' || warningLevel == 'danger') ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: warningLevel == 'danger'
                    ? Colors.red.withValues(alpha: 0.1)
                    : Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber,
                    size: 16,
                    color: warningLevel == 'danger'
                        ? Colors.red[700]
                        : Colors.orange[700],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      warningLevel == 'danger'
                          ? 'Context window almost full! Consider starting a new conversation.'
                          : 'Context usage is getting high. Monitor for potential issues.',
                      style: TextStyle(
                        fontSize: 11,
                        color: warningLevel == 'danger'
                            ? Colors.red[700]
                            : Colors.orange[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 16,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact token badge for messages
class TokenBadge extends StatelessWidget {
  final int tokens;
  final bool isInput;

  const TokenBadge({
    super.key,
    required this.tokens,
    this.isInput = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isInput ? Icons.arrow_upward : Icons.arrow_downward,
            size: 10,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(width: 2),
          Text(
            TokenCounter.formatTokenCount(tokens),
            style: TextStyle(
              fontSize: 9,
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
