# How a board's work adds up day by day, and when it looks like being finished.
# Work is counted in points, or in cards on a board that doesn't use them. A card without points counts as an average one,
# or adding work without estimating it wouldn't move the date.
class Progress
  RECENT = 28.days # the pace is taken from these
  ENOUGH = 14.days # with less history than this, a date would be a guess

  def initialize(board)
    @board = board
    @now = Time.current
    @start = board.progress_from
    @cards = board.cards.one_off.includes(:list, :past_estimates).order(:id).to_a
    @dropped, @counted = @cards.partition { |card| dropped_at(card) }
    @finished = @counted.select { |card| card.list.done }
    estimates = @counted.filter_map(&:points)
    @average = estimates.any? ? estimates.sum.fdiv(estimates.size) : 1
  end

  def as_props
    {
      uses_points: @board.uses_points, total: total.round, finished: finished.round, left: total.round - finished.round,
      without_points: @board.uses_points ? @counted.count { |card| card.points.nil? } : 0,
      target_on: @board.target_on, target_set_on: @board.target_set_at&.to_date,
      finish_on:, estimate_from: (estimate_from if early?), pace_per_week: (pace * 7).round(1),
      growth: (growth if @board.target_set_at), days:
    }
  end

  private

  def total = @total ||= @counted.sum { |card| worth(card) }
  def finished = @finished_worth ||= @finished.sum { |card| worth(card) }

  # Archived before it was finished. A finished card still counts once it is archived.
  def dropped_at(card) = card.list.done ? nil : [card.archived_at, card.list.archived_at].compact.min

  def worth(card, at: @now)
    return 1 unless @board.uses_points

    past = card.past_estimates.select { |estimate| estimate.created_at > at }.min_by(&:created_at)
    (past ? past.points : card.points) || @average
  end

  def estimate_from = (@start + ENOUGH).to_date
  def early? = @now < @start + ENOUGH

  # Work finished in a day
  def pace
    since = [@now - RECENT, @start].max
    @finished.select { |card| card.entered_list_at&.after?(since) }.sum { |card| worth(card) } / [(@now - since) / 1.day, 1].max
  end

  def finish_on
    return if early? || pace.zero? || total == finished

    @now.to_date + ((total - finished) / pace).ceil
  end

  # What has changed since the target was set
  def growth
    set_at = @board.target_set_at
    added = @counted.filter_map do |card|
      new = card.created_at > set_at
      more = worth(card) - (new ? 0 : worth(card, at: set_at))
      next unless new || more.positive?

      changed_at = new ? card.created_at : card.past_estimates.map(&:created_at).max
      { id: card.id, title: card.title, on: changed_at.to_date, points: card.points, was: (worth(card, at: set_at).round unless new), more: }
    end
    smaller = @counted.reject { |card| card.created_at > set_at }.sum { |card| [worth(card, at: set_at) - worth(card), 0].max }
    gone = @dropped.select { |card| card.created_at <= set_at && dropped_at(card) > set_at }.sum { |card| worth(card, at: set_at) }
    more = added.sum { |row| row[:more] }
    days = ((more - smaller - gone) / pace).round if finish_on
    {
      added: more.round, dropped: (smaller + gone).round, days:, # how much later that makes it, or earlier when negative
      cards: added.sort_by { |row| [row[:on], row[:id]] }.reverse.map { |row| row.except(:more) }
    }
  end

  # [day, total, finished] for every day so far
  def days
    all = Hash.new(0)
    done = Hash.new(0)
    @cards.each do |card|
      changes = changes_in(card)
      changes.each { |at, by| all[day(at)] += by }
      next unless card.list.done

      finished_at = card.entered_list_at || @start
      changes.each { |at, by| done[day([at, finished_at].max)] += by }
    end
    sums = [0, 0]
    (@start.to_date..@now.to_date).map do |date|
      sums = [sums[0] + all[date], sums[1] + done[date]]
      [date, *sums.map(&:round)]
    end
  end

  # When a card's work came, grew or shrank, and went
  def changes_in(card)
    dropped = dropped_at(card)
    times = [card.created_at, *(card.past_estimates.map(&:created_at) if @board.uses_points)].uniq.sort
    times = times.select { |at| at >= card.created_at && (dropped.nil? || at < dropped) }
    before = 0
    changes = times.map do |at|
      now = worth(card, at:)
      [at, now - before].tap { before = now }
    end
    dropped ? changes << [dropped, -before] : changes
  end

  # What happened before the chart begins is there from its first day
  def day(time) = [time, @start].max.to_date
end
