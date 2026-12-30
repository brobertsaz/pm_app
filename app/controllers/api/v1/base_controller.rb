module Api
  module V1
    class BaseController < ApplicationController
      before_action :authenticate_user!
      respond_to :json

      rescue_from ActiveRecord::RecordNotFound, with: :not_found
      rescue_from ActiveRecord::RecordInvalid, with: :unprocessable_entity

      private

      def owned_projects
        current_user.projects
      end

      def owned_tasks
        Task.where(project_id: owned_projects.select(:id))
      end

      def not_found
        render json: { error: 'Record not found' }, status: :not_found
      end

      def unprocessable_entity(exception)
        render json: { errors: exception.record.errors.full_messages }, status: :unprocessable_entity
      end
    end
  end
end
