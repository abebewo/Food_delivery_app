import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';

/// Read-only 1–5 star rating row.
class StarRatingRow extends StatelessWidget {
  const StarRatingRow({
    super.key,
    required this.rating,
    this.size = 16,
  });

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starNumber = index + 1;
        IconData icon;
        if (rating >= starNumber - 0.25) {
          icon = Icons.star_rounded;
        } else if (rating >= starNumber - 0.75) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }
        return Icon(
          icon,
          size: size,
          color: AppColors.warning,
        );
      }),
    );
  }
}

/// Interactive 1–5 star picker used when writing a customer review.
class StarRatingSelector extends StatelessWidget {
  const StarRatingSelector({
    super.key,
    required this.selectedRating,
    required this.onChanged,
  });

  final int selectedRating;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final value = index + 1;
        final isFilled = value <= selectedRating;
        return IconButton(
          tooltip: '$value ${value == 1 ? 'star' : 'stars'}',
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged(value),
          icon: Icon(
            isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 32,
            color: isFilled ? AppColors.warning : AppColors.border,
          ),
        );
      }),
    );
  }
}
