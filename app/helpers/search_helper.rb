module SearchHelper
  # The words around a match that isn't in the title, so it is clear why a card was found
  def match_excerpt(card, words)
    word = words.find { |w| !card.title.downcase.include?(w.downcase) } or return
    texts = [card.description, *card.comments.map(&:body), *card.checklist_items.map(&:title), *card.files.map { |f| f.filename.to_s }]
    text = texts.find { |t| t.downcase.include?(word.downcase) }
    excerpt(text, word, radius: 70) if text
  end
end
