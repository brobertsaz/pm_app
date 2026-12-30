class KanbanController < ApplicationController
  # The board across every project. A single project's board lives on the project page.
  def index
    redirect_to project_path(params[:project_id]) if params[:project_id]
  end
end
