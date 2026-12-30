class DashboardController < ApplicationController
  # The Today page. Its tasks and projects come from the API; the JSON here feeds the activity list in Reports.
  def index
    respond_to do |format|
      format.html
      format.json { render json: { recent_activities: recent_activities } }
    end
  end

  private

  def recent_activities
    Activity.joins(:project)
            .where(projects: { user_id: current_user.id })
            .includes(:trackable, :user)
            .recent
            .limit(10)
            .map do |activity|
              {
                id: activity.id,
                description: activity.description,
                action: activity.action,
                icon: activity.icon,
                color: activity.color,
                trackable_type: activity.trackable_type,
                trackable_name: activity.trackable_name,
                created_at: activity.created_at
              }
            end
  end
end
