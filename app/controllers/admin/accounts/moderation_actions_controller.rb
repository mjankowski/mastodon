# frozen_string_literal: true

class Admin::Accounts::ModerationActionsController < Admin::BaseController
  before_action :set_report
  before_action :set_account

  def new
    authorize @target_account, :show?

    @account_action  = Admin::AccountAction.new(action_params.slice(:type, :report_id).merge(send_email_notification: true, include_statuses: true))
    @warning_presets = AccountWarningPreset.all
  end

  def preview
    authorize @report, :show?

    @moderation_action = action_params[:type]
  end

  def create
    authorize @report, :show? if with_report?
    authorize @target_account, :show?

    @account_action = Admin::AccountAction.new(account_action_params)

    case action_params[:type]
    when 'delete', 'mark_as_sensitive'
      Admin::ModerationAction.new(shared_params).save!
    when 'silence', 'suspend', 'none', 'disable', 'sensitive'
      @account_action.save!
    else
      @warning_presets = AccountWarningPreset.all

      return render :new
    end

    redirect_path_success
  end

  private

  def redirect_path_success
    if with_report?
      redirect_to admin_reports_path, notice: I18n.t('admin.reports.processed_msg', id: @report.id)
    else
      redirect_to admin_account_path(@target_account.id)
    end
  end

  def account_action_params
    shared_params
      .merge(target_account: @target_account)
  end

  def shared_params
    {
      current_account: current_account,
      send_email_notification: action_params[:send_email_notification],
      report_id: action_params[:report_id],
      text: action_params[:text],
      type: action_params[:type],
      include_statuses: action_params[:include_statuses],
      warning_preset_id: action_params[:warning_preset_id],
      include_rule_violations: action_params[:include_rule_violations],
    }
  end

  def action_params
    if params.key?(:admin_account_action)
      params.expect(admin_account_action: [:type, :report_id, :send_email_notification, :text, :include_statuses, :warning_preset_id, :include_rule_violations])
    else
      params.permit(:type, :report_id)
    end
  end

  def set_account
    @target_account = Account.find(params[:account_id])
  end

  def set_report
    return unless with_report?

    @report = Report.find(action_params[:report_id])
  end

  def with_report?
    action_params[:report_id].present?
  end
end
