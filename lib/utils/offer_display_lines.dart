/// Format amounts already persisted by the server, without rounding away cents.
/// Never combine rows: order_item_options are stored separately from order_items.
String formatOfferAmount(num amount) {
  final cents = (amount * 100).round();
  return cents % 100 == 0
      ? (cents ~/ 100).toString()
      : (cents / 100).toStringAsFixed(2);
}
