using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Foxio.API.Migrations
{
    /// <inheritdoc />
    public partial class AddTodoSubTasksJson : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "SubTasksJson",
                table: "Todos",
                type: "nvarchar(max)",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "SubTasksJson",
                table: "Todos");
        }
    }
}
