class ReviewModel {
  final String id;
  final int rating;
  final String? comment;

  const ReviewModel({required this.id, required this.rating, this.comment});
}
